import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'oauth_browser_launcher.dart';
import 'secure_token_store.dart';

/// Raised only when credentials are permanently rejected (`invalid_grant`) and
/// the user must re-authenticate. Transient network/5xx errors do NOT log out.
class OAuthReauthRequiredException implements Exception {
  const OAuthReauthRequiredException(this.providerId, this.message);

  final String providerId;
  final String message;

  @override
  String toString() => 'OAuthReauthRequiredException($providerId): $message';
}

/// Raised on transient token endpoint failures (network timeout, HTTP 5xx).
class OAuthTransientException implements Exception {
  const OAuthTransientException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'OAuthTransientException($statusCode): $message';
}

/// OAuth 2.0 PKCE endpoint configuration per cloud storage provider.
class OAuth2ProviderConfig {
  const OAuth2ProviderConfig({
    required this.providerId,
    required this.authorizationEndpoint,
    required this.tokenEndpoint,
    required this.clientId,
    required this.redirectUri,
    required this.scopes,
    this.extraAuthParams = const {},
  });

  final String providerId;
  final Uri authorizationEndpoint;
  final Uri tokenEndpoint;
  final String clientId;
  final String redirectUri;
  final List<String> scopes;
  final Map<String, String> extraAuthParams;

  factory OAuth2ProviderConfig.googleDrive({
    required String clientId,
    String redirectUri = 'com.projetoleitor.app:/oauth2redirect',
  }) {
    return OAuth2ProviderConfig(
      providerId: 'gdrive',
      authorizationEndpoint:
          Uri.parse('https://accounts.google.com/o/oauth2/v2/auth'),
      tokenEndpoint: Uri.parse('https://oauth2.googleapis.com/token'),
      clientId: clientId,
      redirectUri: redirectUri,
      scopes: const [
        'https://www.googleapis.com/auth/drive.appdata',
      ],
      extraAuthParams: const {
        'access_type': 'offline',
        'prompt': 'consent',
      },
    );
  }

  factory OAuth2ProviderConfig.oneDrive({
    required String clientId,
    String redirectUri = 'com.projetoleitor://oauth2redirect/onedrive',
  }) {
    return OAuth2ProviderConfig(
      providerId: 'onedrive',
      authorizationEndpoint: Uri.parse(
        'https://login.microsoftonline.com/common/oauth2/v2.0/authorize',
      ),
      tokenEndpoint: Uri.parse(
        'https://login.microsoftonline.com/common/oauth2/v2.0/token',
      ),
      clientId: clientId,
      redirectUri: redirectUri,
      scopes: const ['Files.ReadWrite.AppFolder', 'offline_access'],
    );
  }

  factory OAuth2ProviderConfig.dropbox({
    required String clientId,
    String redirectUri = 'com.projetoleitor://oauth2redirect/dropbox',
  }) {
    return OAuth2ProviderConfig(
      providerId: 'dropbox',
      authorizationEndpoint:
          Uri.parse('https://www.dropbox.com/oauth2/authorize'),
      tokenEndpoint: Uri.parse('https://api.dropboxapi.com/oauth2/token'),
      clientId: clientId,
      redirectUri: redirectUri,
      scopes: const ['files.content.read', 'files.content.write'],
      extraAuthParams: const {'token_access_type': 'offline'},
    );
  }
}

/// Cryptographic PKCE code_verifier & S256 code_challenge pair (RFC 7636).
class PkcePair {
  const PkcePair({
    required this.codeVerifier,
    required this.codeChallenge,
  });

  final String codeVerifier;
  final String codeChallenge;

  static const _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  static PkcePair generate({Random? random, int length = 64}) {
    final rng = random ?? Random.secure();
    final safeLen = length.clamp(43, 128);
    final verifier = List<String>.generate(
      safeLen,
      (_) => _alphabet[rng.nextInt(_alphabet.length)],
    ).join();
    return PkcePair(
      codeVerifier: verifier,
      codeChallenge: computeChallenge(verifier),
    );
  }

  static String computeChallenge(String verifier) {
    final digest = sha256.convert(ascii.encode(verifier));
    return base64Url.encode(digest.bytes).replaceAll('=', '');
  }

  /// Generates a cryptographically secure URL-safe `state` token for CSRF protection.
  static String generateState({Random? random, int length = 32}) {
    final rng = random ?? Random.secure();
    final safeLen = length.clamp(16, 128);
    return List<String>.generate(
      safeLen,
      (_) => _alphabet[rng.nextInt(_alphabet.length)],
    ).join();
  }
}

class OAuthHttpResponse {
  const OAuthHttpResponse({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

abstract class OAuthHttpTransport {
  Future<OAuthHttpResponse> postForm(Uri uri, Map<String, String> fields);
}

class DartIoOAuthHttpTransport implements OAuthHttpTransport {
  DartIoOAuthHttpTransport({this.timeout = const Duration(seconds: 20)});

  final Duration timeout;

  @override
  Future<OAuthHttpResponse> postForm(
    Uri uri,
    Map<String, String> fields,
  ) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client.postUrl(uri).timeout(timeout);
      req.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
        charset: 'utf-8',
      );
      final encoded = fields.entries
          .map(
            (e) =>
                '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
          )
          .join('&');
      req.write(encoded);
      final resp = await req.close().timeout(timeout);
      final body = await utf8.decodeStream(resp);
      return OAuthHttpResponse(statusCode: resp.statusCode, body: body);
    } finally {
      client.close(force: true);
    }
  }
}

/// OAuth 2.0 PKCE client with single-flight automatic refresh and Keystore/Keychain persistence.
class OAuth2PkceClient {
  OAuth2PkceClient({
    required SecureTokenStore tokenStore,
    OAuthHttpTransport? transport,
    DateTime Function()? now,
  })  : _tokenStore = tokenStore,
        _transport = transport ?? DartIoOAuthHttpTransport(),
        _now = now ?? DateTime.now;

  final SecureTokenStore _tokenStore;
  final OAuthHttpTransport _transport;
  final DateTime Function() _now;
  final Map<String, Future<OAuthTokenSet>> _inFlightRefresh = {};

  /// Builds the authorization URL to launch in the system browser / Custom Tab.
  Uri buildAuthorizationUrl({
    required OAuth2ProviderConfig config,
    required PkcePair pkce,
    required String state,
  }) {
    final params = <String, String>{
      'response_type': 'code',
      'client_id': config.clientId,
      'redirect_uri': config.redirectUri,
      'scope': config.scopes.join(' '),
      'code_challenge': pkce.codeChallenge,
      'code_challenge_method': 'S256',
      'state': state,
      ...config.extraAuthParams,
    };
    return config.authorizationEndpoint.replace(queryParameters: params);
  }

  /// Launches the interactive OAuth 2.0 PKCE flow via [launcher], validates the
  /// returned `state`, exchanges the authorization `code`, and stores tokens.
  Future<OAuthTokenSet> authenticateInteractive({
    required OAuth2ProviderConfig config,
    required OAuthBrowserLauncher launcher,
    PkcePair? pkce,
    String? state,
  }) async {
    final effectivePkce = pkce ?? PkcePair.generate();
    final effectiveState = state ?? PkcePair.generateState();
    final authUrl = buildAuthorizationUrl(
      config: config,
      pkce: effectivePkce,
      state: effectiveState,
    );
    final callbackScheme = Uri.parse(config.redirectUri).scheme;
    if (callbackScheme.isEmpty) {
      throw const OAuthBrowserException(
        'Redirect URI sem scheme válido.',
        code: 'invalid_redirect_uri',
      );
    }
    final callbackUri = await launcher.authorize(
      authorizationUrl: authUrl,
      callbackScheme: callbackScheme,
    );
    final parsed = parseOAuthCallback(
      callbackUri: callbackUri,
      expectedState: effectiveState,
    );
    return exchangeAuthorizationCode(
      config: config,
      code: parsed.code,
      codeVerifier: effectivePkce.codeVerifier,
    );
  }

  /// Exchanges an authorization [code] + [codeVerifier] for tokens and stores them securely.
  Future<OAuthTokenSet> exchangeAuthorizationCode({
    required OAuth2ProviderConfig config,
    required String code,
    required String codeVerifier,
  }) async {
    final resp = await _transport.postForm(config.tokenEndpoint, {
      'grant_type': 'authorization_code',
      'client_id': config.clientId,
      'code': code,
      'redirect_uri': config.redirectUri,
      'code_verifier': codeVerifier,
    });
    final tokens = _parseTokenResponse(
      providerId: config.providerId,
      resp: resp,
    );
    await _tokenStore.write(config.providerId, tokens);
    return tokens;
  }

  /// Returns a valid non-expired access token, refreshing automatically when needed.
  ///
  /// Uses a single-flight lock per provider so concurrent requests share one
  /// refresh round-trip and never invalidate rotating refresh tokens.
  Future<String> getValidAccessToken(
    OAuth2ProviderConfig config, {
    bool forceRefresh = false,
  }) async {
    final stored = await _tokenStore.read(config.providerId);
    if (stored == null) {
      throw OAuthReauthRequiredException(
        config.providerId,
        'Conta não conectada.',
      );
    }

    if (!forceRefresh && !stored.isExpired(now: _now())) {
      return stored.accessToken;
    }

    final existing = _inFlightRefresh[config.providerId];
    if (existing != null) {
      final refreshed = await existing;
      return refreshed.accessToken;
    }

    final future = _refresh(config, stored);
    _inFlightRefresh[config.providerId] = future;
    try {
      final refreshed = await future;
      return refreshed.accessToken;
    } finally {
      unawaited(_inFlightRefresh.remove(config.providerId));
    }
  }

  Future<OAuthTokenSet> _refresh(
    OAuth2ProviderConfig config,
    OAuthTokenSet stored,
  ) async {
    final refreshToken = stored.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      throw OAuthReauthRequiredException(
        config.providerId,
        'Sessão expirada sem refresh token.',
      );
    }

    final resp = await _transport.postForm(config.tokenEndpoint, {
      'grant_type': 'refresh_token',
      'client_id': config.clientId,
      'refresh_token': refreshToken,
    });
    final refreshed = _parseTokenResponse(
      providerId: config.providerId,
      resp: resp,
      fallbackRefreshToken: refreshToken,
    );
    await _tokenStore.write(config.providerId, refreshed);
    return refreshed;
  }

  Future<bool> isConnected(String providerId) async {
    return (await _tokenStore.read(providerId)) != null;
  }

  Future<void> disconnect(String providerId) => _tokenStore.delete(providerId);

  OAuthTokenSet _parseTokenResponse({
    required String providerId,
    required OAuthHttpResponse resp,
    String? fallbackRefreshToken,
  }) {
    if (resp.statusCode >= 500) {
      throw OAuthTransientException(
        'Servidor OAuth indisponível (HTTP ${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (_) {
      throw OAuthTransientException(
        'Resposta OAuth inválida (HTTP ${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final error = (decoded['error'] as String?) ?? '';
      if (error == 'invalid_grant' ||
          error == 'unauthorized_client' ||
          resp.statusCode == 401) {
        throw OAuthReauthRequiredException(
          providerId,
          (decoded['error_description'] as String?) ??
              'Reautenticação necessária ($error).',
        );
      }
      throw OAuthTransientException(
        'Falha OAuth (HTTP ${resp.statusCode}): $error',
        statusCode: resp.statusCode,
      );
    }

    final accessToken = decoded['access_token'] as String?;
    if (accessToken == null || accessToken.isEmpty) {
      throw const OAuthTransientException('Resposta OAuth sem access_token.');
    }

    final expiresInSec = (decoded['expires_in'] as num?)?.toInt() ?? 3600;
    final expiresAt = _now()
        .add(Duration(seconds: expiresInSec))
        .millisecondsSinceEpoch;
    final rotatedRefresh = decoded['refresh_token'] as String?;

    return OAuthTokenSet(
      accessToken: accessToken,
      refreshToken: (rotatedRefresh != null && rotatedRefresh.isNotEmpty)
          ? rotatedRefresh
          : fallbackRefreshToken,
      expiresAtEpochMs: expiresAt,
      tokenType: (decoded['token_type'] as String?) ?? 'Bearer',
      scope: decoded['scope'] as String?,
    );
  }
}

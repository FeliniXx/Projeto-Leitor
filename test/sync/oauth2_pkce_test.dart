import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/network/oauth2_pkce_client.dart';
import 'package:projeto_leitor/core/network/secure_token_store.dart';
import 'package:projeto_leitor/features/sync/data/cloud_http_client.dart';

class _FakeOAuthTransport implements OAuthHttpTransport {
  int postCount = 0;
  OAuthHttpResponse Function(Uri uri, Map<String, String> fields)? handler;

  @override
  Future<OAuthHttpResponse> postForm(
    Uri uri,
    Map<String, String> fields,
  ) async {
    postCount++;
    return handler!(uri, fields);
  }
}

class _FakeCloudHttpTransport implements CloudHttpTransport {
  final List<String?> seenAuthHeaders = [];
  int calls = 0;
  CloudHttpResponse Function(int callIndex, String method, Uri uri)? handler;

  @override
  Future<CloudHttpResponse> send({
    required String method,
    required Uri uri,
    Map<String, String> headers = const {},
    Uint8List? body,
  }) async {
    calls++;
    seenAuthHeaders.add(headers['authorization']);
    return handler!(calls, method, uri);
  }
}

void main() {
  group('OAuth2PkceClient', () {
    late InMemorySecureTokenStore store;
    late _FakeOAuthTransport transport;
    late DateTime clock;
    late OAuth2ProviderConfig config;

    setUp(() {
      store = InMemorySecureTokenStore();
      transport = _FakeOAuthTransport();
      clock = DateTime(2026, 12, 5, 12, 0, 0);
      config = OAuth2ProviderConfig.googleDrive(clientId: 'client-123');
    });

    test('generates RFC 7636 PKCE verifier/challenge and builds auth URI', () {
      final pkce = PkcePair.generate();
      expect(pkce.codeVerifier.length, equals(64));
      expect(pkce.codeChallenge, equals(PkcePair.computeChallenge(pkce.codeVerifier)));
      expect(pkce.codeChallenge.contains('='), isFalse);

      final client = OAuth2PkceClient(tokenStore: store, transport: transport);
      final url = client.buildAuthorizationUrl(
        config: config,
        pkce: pkce,
        state: 'state-xyz',
      );
      expect(url.queryParameters['code_challenge_method'], equals('S256'));
      expect(url.queryParameters['code_challenge'], equals(pkce.codeChallenge));
      expect(url.queryParameters['state'], equals('state-xyz'));
    });

    test('automatically refreshes expired token without logging out user and coalesces concurrent calls',
        () async {
      await store.write(
        config.providerId,
        OAuthTokenSet(
          accessToken: 'expired-access',
          refreshToken: 'stable-refresh',
          expiresAtEpochMs: clock
              .subtract(const Duration(minutes: 5))
              .millisecondsSinceEpoch,
        ),
      );

      transport.handler = (uri, fields) {
        expect(fields['grant_type'], equals('refresh_token'));
        expect(fields['refresh_token'], equals('stable-refresh'));
        return OAuthHttpResponse(
          statusCode: 200,
          body: jsonEncode({
            'access_token': 'fresh-access-token',
            'expires_in': 3600,
          }),
        );
      };

      final client = OAuth2PkceClient(
        tokenStore: store,
        transport: transport,
        now: () => clock,
      );

      // 5 concurrent callers share a single refresh round-trip (single-flight).
      final tokens = await Future.wait(
        List.generate(5, (_) => client.getValidAccessToken(config)),
      );
      expect(tokens, everyElement('fresh-access-token'));
      expect(transport.postCount, equals(1));

      // Preserves existing refresh_token when server does not rotate it.
      final persisted = await store.read(config.providerId);
      expect(persisted?.accessToken, equals('fresh-access-token'));
      expect(persisted?.refreshToken, equals('stable-refresh'));
    });

    test('throws OAuthTransientException on 503 without deleting tokens, and OAuthReauthRequiredException on invalid_grant',
        () async {
      await store.write(
        config.providerId,
        OAuthTokenSet(
          accessToken: 'old',
          refreshToken: 'ref-1',
          expiresAtEpochMs: clock.millisecondsSinceEpoch - 1000,
        ),
      );

      final client = OAuth2PkceClient(
        tokenStore: store,
        transport: transport,
        now: () => clock,
      );

      transport.handler = (_, __) =>
          const OAuthHttpResponse(statusCode: 503, body: 'unavailable');
      await expectLater(
        client.getValidAccessToken(config),
        throwsA(isA<OAuthTransientException>()),
      );
      expect(await store.read(config.providerId), isNotNull);

      transport.handler = (_, __) => OAuthHttpResponse(
            statusCode: 400,
            body: jsonEncode({'error': 'invalid_grant'}),
          );
      await expectLater(
        client.getValidAccessToken(config),
        throwsA(isA<OAuthReauthRequiredException>()),
      );
    });

    test('AuthorizedCloudHttpClient refreshes token once on HTTP 401 and retries request',
        () async {
      await store.write(
        config.providerId,
        OAuthTokenSet(
          accessToken: 'stale-but-not-yet-expired',
          refreshToken: 'ref-ok',
          expiresAtEpochMs:
              clock.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
        ),
      );
      transport.handler = (_, __) => OAuthHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'access_token': 'renewed-token',
              'expires_in': 3600,
            }),
          );

      final cloudTransport = _FakeCloudHttpTransport()
        ..handler = (callIndex, _, __) {
          if (callIndex == 1) {
            return CloudHttpResponse(statusCode: 401, bodyBytes: Uint8List(0));
          }
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(utf8.encode('{"ok":true}')),
          );
        };

      final oauth = OAuth2PkceClient(
        tokenStore: store,
        transport: transport,
        now: () => clock,
      );
      final http = AuthorizedCloudHttpClient(
        oauthClient: oauth,
        config: config,
        transport: cloudTransport,
      );

      final resp = await http.send(
        method: 'GET',
        uri: Uri.https('example.com', '/test'),
      );
      expect(resp.statusCode, equals(200));
      expect(cloudTransport.calls, equals(2));
      expect(
        cloudTransport.seenAuthHeaders,
        equals([
          'Bearer stale-but-not-yet-expired',
          'Bearer renewed-token',
        ]),
      );
    });
  });
}

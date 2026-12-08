import 'package:flutter/services.dart';

import '../platform/platform_channels.dart';

/// Raised when the user cancels or denies interactive OAuth authentication.
class OAuthBrowserCancelledException implements Exception {
  const OAuthBrowserCancelledException([
    this.message = 'Login cancelado pelo usuário.',
  ]);

  final String message;

  @override
  String toString() => 'OAuthBrowserCancelledException: $message';
}

/// Raised when launching the native OAuth browser or parsing the callback fails.
class OAuthBrowserException implements Exception {
  const OAuthBrowserException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'OAuthBrowserException($code): $message';
}

/// Validated authorization code and state returned by an OAuth 2.0 redirect URI.
class OAuthCallbackResult {
  const OAuthCallbackResult({
    required this.code,
    required this.state,
  });

  final String code;
  final String state;
}

/// Validates [callbackUri] against [expectedState] (CSRF protection) and extracts
/// the authorization `code`, mapping `access_denied`/`cancelled` to cancellation.
OAuthCallbackResult parseOAuthCallback({
  required Uri callbackUri,
  required String expectedState,
}) {
  final params = callbackUri.queryParameters;
  final error = params['error']?.trim();
  if (error != null && error.isNotEmpty) {
    final description = params['error_description']?.trim();
    if (error == 'access_denied' || error == 'cancelled') {
      throw OAuthBrowserCancelledException(
        description?.isNotEmpty == true
            ? description!
            : 'Permissão de acesso recusada pelo usuário.',
      );
    }
    final detail =
        description?.isNotEmpty == true ? '$error ($description)' : error;
    throw OAuthBrowserException(
      'Erro retornado pelo provedor OAuth: $detail',
      code: error,
    );
  }

  final state = params['state'];
  if (state == null || state != expectedState) {
    throw const OAuthBrowserException(
      'Parâmetro state inválido (possível CSRF).',
      code: 'state_mismatch',
    );
  }

  final code = params['code'];
  if (code == null || code.isEmpty) {
    throw const OAuthBrowserException(
      'Callback OAuth sem código de autorização.',
      code: 'missing_code',
    );
  }

  return OAuthCallbackResult(code: code, state: state);
}

/// Launches the OS system browser / Chrome Custom Tab / ASWebAuthenticationSession
/// for OAuth 2.0 authorization and resolves with the redirected callback [Uri].
abstract class OAuthBrowserLauncher {
  Future<Uri> authorize({
    required Uri authorizationUrl,
    required String callbackScheme,
  });
}

/// MethodChannel implementation backed by `OAuthBrowserPlugin` (Android) and
/// `OAuthBrowserBridge` (iOS).
class MethodChannelOAuthBrowserLauncher implements OAuthBrowserLauncher {
  MethodChannelOAuthBrowserLauncher({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.oauth);

  final MethodChannel _channel;

  @override
  Future<Uri> authorize({
    required Uri authorizationUrl,
    required String callbackScheme,
  }) async {
    try {
      final raw = await _channel.invokeMethod<String>('authorize', {
        'url': authorizationUrl.toString(),
        'callbackScheme': callbackScheme,
      });
      if (raw == null || raw.trim().isEmpty) {
        throw const OAuthBrowserException(
          'Callback OAuth vazio retornado pelo sistema.',
          code: 'empty_callback',
        );
      }
      final parsed = Uri.tryParse(raw.trim());
      if (parsed == null || !parsed.hasScheme) {
        throw const OAuthBrowserException(
          'URI de callback OAuth inválida.',
          code: 'invalid_callback',
        );
      }
      return parsed;
    } on PlatformException catch (e) {
      if (e.code == 'cancelled') {
        throw OAuthBrowserCancelledException(
          e.message ?? 'Login cancelado pelo usuário.',
        );
      }
      throw OAuthBrowserException(
        e.message ?? 'Falha ao abrir navegador OAuth.',
        code: e.code,
      );
    } on MissingPluginException {
      throw const OAuthBrowserException(
        'Lançador OAuth nativo indisponível nesta plataforma.',
        code: 'unavailable',
      );
    }
  }
}

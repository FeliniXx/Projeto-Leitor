import 'dart:convert';

import 'package:flutter/services.dart';

import '../platform/platform_channels.dart';

/// Persisted OAuth 2.0 token bundle for a connected cloud provider.
class OAuthTokenSet {
  const OAuthTokenSet({
    required this.accessToken,
    required this.expiresAtEpochMs,
    this.refreshToken,
    this.tokenType = 'Bearer',
    this.scope,
  });

  final String accessToken;
  final String? refreshToken;
  final int expiresAtEpochMs;
  final String tokenType;
  final String? scope;

  bool isExpired({
    DateTime? now,
    Duration skew = const Duration(seconds: 60),
  }) {
    final currentMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return currentMs + skew.inMilliseconds >= expiresAtEpochMs;
  }

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'expires_at_ms': expiresAtEpochMs,
        'token_type': tokenType,
        'scope': scope,
      };

  String toJsonString() => jsonEncode(toJson());

  factory OAuthTokenSet.fromJson(Map<String, dynamic> json) => OAuthTokenSet(
        accessToken: json['access_token'] as String,
        refreshToken: json['refresh_token'] as String?,
        expiresAtEpochMs: (json['expires_at_ms'] as num).toInt(),
        tokenType: (json['token_type'] as String?) ?? 'Bearer',
        scope: json['scope'] as String?,
      );

  static OAuthTokenSet? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return OAuthTokenSet.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}

/// Abstract secure key-value store backed by Android Keystore / iOS Keychain.
abstract class SecureTokenStore {
  Future<OAuthTokenSet?> read(String providerId);
  Future<void> write(String providerId, OAuthTokenSet tokens);
  Future<void> delete(String providerId);
}

/// Platform MethodChannel (`projeto_leitor/secure_storage`) delegating to
/// Android Keystore AES-GCM and iOS Keychain, with an in-memory fallback when
/// running without native plugins (e.g. desktop / tests).
class MethodChannelSecureTokenStore implements SecureTokenStore {
  MethodChannelSecureTokenStore({MethodChannel? channel})
      : _channel =
            channel ?? const MethodChannel(PlatformChannels.secureStorage);

  final MethodChannel _channel;
  final Map<String, OAuthTokenSet> _fallback = {};

  String _keyFor(String providerId) => 'oauth_tokens_$providerId';

  @override
  Future<OAuthTokenSet?> read(String providerId) async {
    try {
      final raw = await _channel.invokeMethod<String>(
        'read',
        {'key': _keyFor(providerId)},
      );
      return OAuthTokenSet.tryParse(raw);
    } on MissingPluginException {
      return _fallback[providerId];
    }
  }

  @override
  Future<void> write(String providerId, OAuthTokenSet tokens) async {
    try {
      await _channel.invokeMethod<void>(
        'write',
        {'key': _keyFor(providerId), 'value': tokens.toJsonString()},
      );
    } on MissingPluginException {
      _fallback[providerId] = tokens;
    }
  }

  @override
  Future<void> delete(String providerId) async {
    try {
      await _channel.invokeMethod<void>(
        'delete',
        {'key': _keyFor(providerId)},
      );
    } on MissingPluginException {
      _fallback.remove(providerId);
    }
  }
}

/// Pure in-memory token store for deterministic unit & integration tests.
class InMemorySecureTokenStore implements SecureTokenStore {
  final Map<String, OAuthTokenSet> _store = {};

  @override
  Future<OAuthTokenSet?> read(String providerId) async => _store[providerId];

  @override
  Future<void> write(String providerId, OAuthTokenSet tokens) async {
    _store[providerId] = tokens;
  }

  @override
  Future<void> delete(String providerId) async {
    _store.remove(providerId);
  }
}

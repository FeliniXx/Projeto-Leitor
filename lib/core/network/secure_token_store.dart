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

/// Generic encrypted key-value store for non-OAuth secrets (e.g. VoiceClone API key).
abstract class SecureSecretStore {
  Future<String?> readSecret(String key);
  Future<void> writeSecret(String key, String value);
  Future<void> deleteSecret(String key);
}

/// Platform MethodChannel (`projeto_leitor/secure_storage`) delegating to
/// Android Keystore AES-GCM and iOS Keychain, with an in-memory fallback when
/// running without native plugins (e.g. desktop / tests).
class MethodChannelSecureTokenStore
    implements SecureTokenStore, SecureSecretStore {
  MethodChannelSecureTokenStore({MethodChannel? channel})
      : _channel =
            channel ?? const MethodChannel(PlatformChannels.secureStorage);

  final MethodChannel _channel;
  final Map<String, OAuthTokenSet> _fallback = {};
  final Map<String, String> _rawFallback = {};

  String _keyFor(String providerId) => 'oauth_tokens_$providerId';
  String _secretKeyFor(String key) => 'secret_$key';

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

  @override
  Future<String?> readSecret(String key) async {
    try {
      return await _channel.invokeMethod<String>(
        'read',
        {'key': _secretKeyFor(key)},
      );
    } on MissingPluginException {
      return _rawFallback[key];
    }
  }

  @override
  Future<void> writeSecret(String key, String value) async {
    try {
      await _channel.invokeMethod<void>(
        'write',
        {'key': _secretKeyFor(key), 'value': value},
      );
    } on MissingPluginException {
      _rawFallback[key] = value;
    }
  }

  @override
  Future<void> deleteSecret(String key) async {
    try {
      await _channel.invokeMethod<void>(
        'delete',
        {'key': _secretKeyFor(key)},
      );
    } on MissingPluginException {
      _rawFallback.remove(key);
    }
  }
}

/// Pure in-memory token store for deterministic unit & integration tests.
class InMemorySecureTokenStore implements SecureTokenStore, SecureSecretStore {
  final Map<String, OAuthTokenSet> _store = {};
  final Map<String, String> _secrets = {};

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

  @override
  Future<String?> readSecret(String key) async => _secrets[key];

  @override
  Future<void> writeSecret(String key, String value) async {
    _secrets[key] = value;
  }

  @override
  Future<void> deleteSecret(String key) async {
    _secrets.remove(key);
  }
}

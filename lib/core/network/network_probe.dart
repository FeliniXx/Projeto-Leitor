import 'dart:io';

import 'package:flutter/services.dart';

import '../platform/platform_channels.dart';

typedef HostLookupFn = Future<List<InternetAddress>> Function(String host);

/// Queries whether the active connection is unmetered (e.g. Wi-Fi or Ethernet).
abstract class NetworkMeteredChecker {
  Future<bool> isUnmeteredOrWifi();
}

/// MethodChannel implementation backed by `ConnectivityManager` (Android) and
/// `NWPathMonitor` (iOS). Falls back to `true` when unavailable (desktop/tests).
class MethodChannelNetworkMeteredChecker implements NetworkMeteredChecker {
  MethodChannelNetworkMeteredChecker({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.network);

  final MethodChannel _channel;

  @override
  Future<bool> isUnmeteredOrWifi() async {
    try {
      final result = await _channel.invokeMethod<bool>('isUnmetered');
      return result ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }
}

/// Lightweight, TTL-cached DNS reachability probe for deciding whether
/// optional cloud features (cloned TTS voice, LLM enrichment, cloud sync)
/// can attempt network calls without delaying offline-first flows.
class NetworkReachabilityProbe {
  NetworkReachabilityProbe({
    HostLookupFn? lookup,
    this.probeHost = 'example.com',
    this.cacheTtl = const Duration(seconds: 20),
    this.timeout = const Duration(seconds: 2),
    DateTime Function()? clock,
  })  : _lookup = lookup ?? InternetAddress.lookup,
        _clock = clock ?? DateTime.now;

  final HostLookupFn _lookup;
  final String probeHost;
  final Duration cacheTtl;
  final Duration timeout;
  final DateTime Function() _clock;

  DateTime? _lastCheckedAt;
  bool _lastResult = false;

  /// Clears cached reachability so the next [isOnline] performs a fresh check.
  void invalidateCache() {
    _lastCheckedAt = null;
  }

  /// Returns `true` if DNS resolution succeeds within [timeout], caching
  /// results for [cacheTtl] to avoid repeated lookups.
  Future<bool> isOnline() async {
    final now = _clock();
    final last = _lastCheckedAt;
    if (last != null && now.difference(last) < cacheTtl) {
      return _lastResult;
    }

    try {
      final addresses = await _lookup(probeHost).timeout(timeout);
      _lastResult =
          addresses.isNotEmpty && addresses.first.rawAddress.isNotEmpty;
    } catch (_) {
      _lastResult = false;
    }
    _lastCheckedAt = now;
    return _lastResult;
  }
}

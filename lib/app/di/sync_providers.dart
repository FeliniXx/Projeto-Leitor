import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/network_probe.dart';
import '../../core/network/oauth2_pkce_client.dart';
import '../../core/network/secure_token_store.dart';
import '../../features/sync/application/sync_engine.dart';
import '../../features/sync/domain/cloud_storage_provider.dart';
import 'database_providers.dart';

final networkReachabilityProbeProvider = Provider<NetworkReachabilityProbe>(
  (ref) => NetworkReachabilityProbe(),
);

/// Cached reachability callback used to gate optional cloud calls (TTS/Sync).
final networkProbeProvider = Provider<Future<bool> Function()>((ref) {
  return ref.watch(networkReachabilityProbeProvider).isOnline;
});

final secureTokenStoreProvider = Provider<SecureTokenStore>((ref) {
  return MethodChannelSecureTokenStore();
});

final oauth2PkceClientProvider = Provider<OAuth2PkceClient>((ref) {
  return OAuth2PkceClient(tokenStore: ref.watch(secureTokenStoreProvider));
});

class ActiveCloudProviderNotifier extends Notifier<CloudProviderType?> {
  @override
  CloudProviderType? build() => null;

  void select(CloudProviderType? type) => state = type;
}

final activeCloudProviderTypeProvider =
    NotifierProvider<ActiveCloudProviderNotifier, CloudProviderType?>(
  ActiveCloudProviderNotifier.new,
);

final cloudStorageProvider = Provider<CloudStorageProvider?>((ref) => null);

final pendingCloudSyncCountProvider = StreamProvider<int>((ref) {
  return ref.watch(syncDaoProvider).watchPendingCloudCount();
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    syncDao: ref.watch(syncDaoProvider),
    deviceId: 'local-device',
    providerResolver: () => ref.read(cloudStorageProvider),
    isOnline: ref.watch(networkProbeProvider),
  );
  ref.onDispose(() => unawaited(engine.dispose()));
  return engine;
});

final syncStateProvider = StreamProvider<SyncState>((ref) {
  return ref.watch(syncEngineProvider).states;
});

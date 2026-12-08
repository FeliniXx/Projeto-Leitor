import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/network_probe.dart';
import '../../core/network/oauth2_pkce_client.dart';
import '../../core/network/oauth_browser_launcher.dart';
import '../../core/network/secure_token_store.dart';
import '../../core/storage/device_id_store.dart';
import '../../features/sync/application/cloud_pdf_transfer_service.dart';
import '../../features/sync/application/sync_engine.dart';
import '../../features/sync/data/cloud_http_client.dart';
import '../../features/sync/data/dropbox_provider.dart';
import '../../features/sync/data/google_drive_provider.dart';
import '../../features/sync/data/onedrive_provider.dart';
import '../../features/sync/domain/cloud_oauth_config.dart';
import '../../features/sync/domain/cloud_storage_provider.dart';
import 'database_providers.dart';
import 'settings_providers.dart';

final networkReachabilityProbeProvider = Provider<NetworkReachabilityProbe>(
  (ref) => NetworkReachabilityProbe(),
);

/// Cached reachability callback used to gate optional cloud calls (TTS/Sync).
final networkProbeProvider = Provider<Future<bool> Function()>((ref) {
  return ref.watch(networkReachabilityProbeProvider).isOnline;
});

final networkMeteredCheckerProvider = Provider<NetworkMeteredChecker>((ref) {
  return MethodChannelNetworkMeteredChecker();
});

final secureTokenStoreProvider = Provider<SecureTokenStore>((ref) {
  return MethodChannelSecureTokenStore();
});

final oauthBrowserLauncherProvider = Provider<OAuthBrowserLauncher>((ref) {
  return MethodChannelOAuthBrowserLauncher();
});

final oauthHttpTransportProvider = Provider<OAuthHttpTransport>((ref) {
  return DartIoOAuthHttpTransport();
});

final cloudHttpTransportProvider = Provider<CloudHttpTransport>((ref) {
  return DartIoCloudHttpTransport();
});

final cloudOAuthEnvironmentProvider = Provider<CloudOAuthEnvironment>((ref) {
  return const CloudOAuthEnvironment();
});

final oauth2PkceClientProvider = Provider<OAuth2PkceClient>((ref) {
  return OAuth2PkceClient(
    tokenStore: ref.watch(secureTokenStoreProvider),
    transport: ref.watch(oauthHttpTransportProvider),
  );
});

class ActiveCloudProviderNotifier extends Notifier<CloudProviderType?> {
  bool _hydrated = false;

  @override
  CloudProviderType? build() {
    if (!_hydrated) {
      _hydrated = true;
      unawaited(_hydrateConnectedProvider());
    }
    return null;
  }

  void select(CloudProviderType? type) => state = type;

  Future<void> _hydrateConnectedProvider() async {
    try {
      final env = ref.read(cloudOAuthEnvironmentProvider);
      final oauth = ref.read(oauth2PkceClientProvider);
      for (final type in CloudProviderType.values) {
        if (!env.isConfigured(type)) continue;
        final connected = await oauth.isConnected(type.id);
        if (!ref.mounted) return;
        if (connected && state == null) {
          state = type;
          return;
        }
      }
    } catch (_) {
      // Never block cold start or widget tests when native Keystore/Keychain is absent.
    }
  }
}

final activeCloudProviderTypeProvider =
    NotifierProvider<ActiveCloudProviderNotifier, CloudProviderType?>(
  ActiveCloudProviderNotifier.new,
);

final cloudStorageProvider = Provider<CloudStorageProvider?>((ref) {
  final activeType = ref.watch(activeCloudProviderTypeProvider);
  if (activeType == null) return null;

  final env = ref.watch(cloudOAuthEnvironmentProvider);
  final config = env.configFor(activeType);
  if (config == null) return null;

  final httpClient = AuthorizedCloudHttpClient(
    oauthClient: ref.watch(oauth2PkceClientProvider),
    config: config,
    transport: ref.watch(cloudHttpTransportProvider),
  );

  switch (activeType) {
    case CloudProviderType.googleDrive:
      return GoogleDriveProvider(httpClient: httpClient);
    case CloudProviderType.oneDrive:
      return OneDriveProvider(httpClient: httpClient);
    case CloudProviderType.dropbox:
      return DropboxProvider(httpClient: httpClient);
  }
});

final deviceIdStoreProvider = Provider<DeviceIdStore>((ref) {
  return FileDeviceIdStore();
});

final pendingCloudSyncCountProvider = StreamProvider<int>((ref) {
  return ref.watch(syncDaoProvider).watchPendingCloudCount();
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    syncDao: ref.watch(syncDaoProvider),
    deviceIdResolver: () => ref.read(deviceIdStoreProvider).getOrCreateDeviceId(),
    providerResolver: () => ref.read(cloudStorageProvider),
    isOnline: ref.watch(networkProbeProvider),
    isUnmeteredConnection: () =>
        ref.read(networkMeteredCheckerProvider).isUnmeteredOrWifi(),
    isAutoSyncEnabled: () => ref.read(appSettingsProvider).autoSyncEnabled,
    isWifiOnlyEnabled: () => ref.read(appSettingsProvider).autoSyncOnWifiOnly,
  );
  ref.onDispose(() => unawaited(engine.dispose()));
  return engine;
});

final syncStateProvider = StreamProvider<SyncState>((ref) {
  return ref.watch(syncEngineProvider).states;
});

final cloudPdfTransferServiceProvider = Provider<CloudPdfTransferService>((ref) {
  final service = CloudPdfTransferService(
    booksDao: ref.watch(booksDaoProvider),
    fileVault: ref.watch(fileVaultProvider),
    providerResolver: () => ref.read(cloudStorageProvider),
    isOnline: ref.watch(networkProbeProvider),
    isUnmeteredConnection: () =>
        ref.read(networkMeteredCheckerProvider).isUnmeteredOrWifi(),
    isWifiOnlyEnabled: () => ref.read(appSettingsProvider).autoSyncOnWifiOnly,
  );
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

final pdfTransferStatesProvider =
    StreamProvider<Map<String, PdfTransferState>>((ref) {
  return ref.watch(cloudPdfTransferServiceProvider).states;
});

enum CloudSyncAuthOutcome {
  success,
  cancelled,
  notConfigured,
  offline,
  error,
}

class CloudSyncAuthResult {
  const CloudSyncAuthResult({
    required this.outcome,
    required this.message,
  });

  final CloudSyncAuthOutcome outcome;
  final String message;

  bool get isSuccess => outcome == CloudSyncAuthOutcome.success;
}

/// Coordinates interactive OAuth 2.0 PKCE login, token revocation/cleanup, and
/// Wi-Fi-aware manual/automatic synchronization for [CloudSyncScreen].
class CloudSyncController {
  CloudSyncController(this._ref);

  final Ref _ref;

  Future<CloudSyncAuthResult> connect(CloudProviderType type) async {
    final env = _ref.read(cloudOAuthEnvironmentProvider);
    final config = env.configFor(type);
    if (config == null) {
      final varName = switch (type) {
        CloudProviderType.googleDrive => 'GOOGLE_DRIVE_CLIENT_ID',
        CloudProviderType.oneDrive => 'ONEDRIVE_CLIENT_ID',
        CloudProviderType.dropbox => 'DROPBOX_CLIENT_ID',
      };
      return CloudSyncAuthResult(
        outcome: CloudSyncAuthOutcome.notConfigured,
        message:
            'Configure --dart-define=$varName para conectar ao ${type.label}. '
            'Veja docs/CONFIGURACAO_GOOGLE_DRIVE_OAUTH.md.',
      );
    }

    final isOnline = await _ref.read(networkProbeProvider)();
    if (!isOnline) {
      return const CloudSyncAuthResult(
        outcome: CloudSyncAuthOutcome.offline,
        message: 'Sem conexão com a internet para concluir o login.',
      );
    }

    final oauth = _ref.read(oauth2PkceClientProvider);
    final launcher = _ref.read(oauthBrowserLauncherProvider);

    try {
      await oauth.authenticateInteractive(
        config: config,
        launcher: launcher,
      );
      _ref.read(activeCloudProviderTypeProvider.notifier).select(type);

      if (_ref.read(appSettingsProvider).autoSyncEnabled) {
        unawaited(_ref.read(syncEngineProvider).runAutoSync());
      }

      return CloudSyncAuthResult(
        outcome: CloudSyncAuthOutcome.success,
        message: '${type.label} conectado com sucesso (${type.storageScopeLabel}).',
      );
    } on OAuthBrowserCancelledException catch (e) {
      return CloudSyncAuthResult(
        outcome: CloudSyncAuthOutcome.cancelled,
        message: e.message,
      );
    } on OAuthBrowserException catch (e) {
      return CloudSyncAuthResult(
        outcome: CloudSyncAuthOutcome.error,
        message: e.message,
      );
    } on OAuthTransientException catch (e) {
      return CloudSyncAuthResult(
        outcome: CloudSyncAuthOutcome.error,
        message: e.message,
      );
    } on OAuthReauthRequiredException catch (e) {
      return CloudSyncAuthResult(
        outcome: CloudSyncAuthOutcome.error,
        message: e.message,
      );
    } catch (e) {
      return CloudSyncAuthResult(
        outcome: CloudSyncAuthOutcome.error,
        message: 'Erro ao conectar ${type.label}: $e',
      );
    }
  }

  Future<void> disconnect(CloudProviderType type) async {
    await _ref.read(oauth2PkceClientProvider).disconnect(type.id);
    if (_ref.read(activeCloudProviderTypeProvider) == type) {
      _ref.read(activeCloudProviderTypeProvider.notifier).select(null);
    }
    _ref.read(syncEngineProvider).resetToIdle();
  }

  Future<SyncState> syncManual({bool bypassWifiOnly = false}) {
    return _ref
        .read(syncEngineProvider)
        .syncNow(respectWifiPolicy: !bypassWifiOnly);
  }
}

final cloudSyncControllerProvider = Provider<CloudSyncController>((ref) {
  return CloudSyncController(ref);
});

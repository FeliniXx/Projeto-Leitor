import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../application/sync_engine.dart';
import '../domain/cloud_storage_provider.dart';

/// Cloud synchronization configuration & status screen (Google Drive, OneDrive, Dropbox).
class CloudSyncScreen extends ConsumerStatefulWidget {
  const CloudSyncScreen({super.key});

  @override
  ConsumerState<CloudSyncScreen> createState() => _CloudSyncScreenState();
}

class _CloudSyncScreenState extends ConsumerState<CloudSyncScreen> {
  CloudProviderType? _connectingProvider;
  bool _uploadingPdfs = false;

  Future<void> _handleBackupPdfs({bool bypassWifiOnly = false}) async {
    if (_uploadingPdfs) return;
    setState(() => _uploadingPdfs = true);
    try {
      final report = await ref
          .read(cloudPdfTransferServiceProvider)
          .uploadPendingLocalBooks(bypassWifiOnly: bypassWifiOnly);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(report.message),
          action: report.waitingForWifiCount > 0
              ? SnackBarAction(
                  label: 'Usar dados móveis',
                  onPressed: () =>
                      unawaited(_handleBackupPdfs(bypassWifiOnly: true)),
                )
              : null,
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingPdfs = false);
    }
  }

  Future<void> _handleConnect(CloudProviderType type) async {
    if (_connectingProvider != null) return;
    setState(() => _connectingProvider = type);
    try {
      final result = await ref.read(cloudSyncControllerProvider).connect(type);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _connectingProvider = null);
      }
    }
  }

  Future<void> _handleDisconnect(CloudProviderType type) async {
    await ref.read(cloudSyncControllerProvider).disconnect(type);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${type.label} desconectado. Modo 100% offline mantido.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeType = ref.watch(activeCloudProviderTypeProvider);
    final pendingCount = ref.watch(pendingCloudSyncCountProvider).value ?? 0;
    final syncState = ref.watch(syncStateProvider).value ?? const SyncState.idle();
    final settings = ref.watch(appSettingsProvider);
    final env = ref.watch(cloudOAuthEnvironmentProvider);
    final controller = ref.read(cloudSyncControllerProvider);
    final visibleProviders = CloudProviderType.values
        .where((type) => env.isConfigured(type) || activeType == type)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sincronização em Nuvem'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _statusIcon(syncState.status),
                        color: _statusColor(syncState.status),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _statusLabel(syncState),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Alterações pendentes na fila offline: $pendingCount',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sincronização automática: ${settings.autoSyncEnabled ? "Ativada" : "Desativada"} • '
                    'Somente Wi-Fi: ${settings.autoSyncOnWifiOnly ? "Ativado" : "Desativado"}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (syncState.lastError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      syncState.lastError!,
                      style: TextStyle(color: Colors.orange.shade800),
                    ),
                  ],
                  if (syncState.nextRetryDelay != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Próxima tentativa automática (backoff): '
                      '${syncState.nextRetryDelay!.inSeconds}s',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const ValueKey('btn-sync-now'),
                        onPressed: activeType == null ||
                                syncState.status == SyncStatus.syncing
                            ? null
                            : () => unawaited(controller.syncManual()),
                        icon: const Icon(Icons.sync),
                        label: const Text('Sincronizar agora'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('btn-upload-pdfs-cloud'),
                        onPressed: activeType == null || _uploadingPdfs
                            ? null
                            : () => unawaited(_handleBackupPdfs()),
                        icon: _uploadingPdfs
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.cloud_upload_outlined),
                        label: const Text('Backup de PDFs'),
                      ),
                      if (syncState.status == SyncStatus.waitingForWifi)
                        TextButton(
                          key: const ValueKey('btn-sync-bypass-wifi'),
                          onPressed: () => unawaited(
                            controller.syncManual(bypassWifiOnly: true),
                          ),
                          child: const Text('Sincronizar usando dados móveis'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Provedores disponíveis (OAuth 2.0 PKCE + Keystore/Keychain)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          if (visibleProviders.isEmpty)
            Card(
              key: const ValueKey('cloud-not-configured-card'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.cloud_off_outlined,
                          color: Colors.blueGrey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sincronização em nuvem indisponível nesta versão',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Seus livros, anotações e progresso continuam salvos 100% offline neste dispositivo. '
                      'Assim que um provedor for habilitado no aplicativo, ele aparecerá aqui.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          else
            for (final type in visibleProviders)
              _buildProviderCard(
                type: type,
                activeType: activeType,
              ),
        ],
      ),
    );
  }

  Widget _buildProviderCard({
    required CloudProviderType type,
    required CloudProviderType? activeType,
  }) {
    final isConnected = activeType == type;
    final isConnecting = _connectingProvider == type;
    final subtitleText = isConnected
        ? '${type.storageScopeLabel} • Conectado'
        : type.storageScopeLabel;

    return Card(
      child: ListTile(
        leading: Icon(_providerIcon(type)),
        title: Text(type.label),
        subtitle: Text(subtitleText),
        trailing: isConnected
            ? TextButton(
                key: ValueKey('btn-disconnect-${type.id}'),
                onPressed: _connectingProvider != null
                    ? null
                    : () => unawaited(_handleDisconnect(type)),
                child: const Text('Desconectar'),
              )
            : FilledButton.tonal(
                key: ValueKey('btn-connect-${type.id}'),
                onPressed: _connectingProvider != null
                    ? null
                    : () => unawaited(_handleConnect(type)),
                child: isConnecting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Conectar'),
              ),
      ),
    );
  }

  IconData _providerIcon(CloudProviderType type) => switch (type) {
        CloudProviderType.googleDrive => Icons.add_to_drive,
        CloudProviderType.oneDrive => Icons.cloud_outlined,
        CloudProviderType.dropbox => Icons.inventory_2_outlined,
      };

  IconData _statusIcon(SyncStatus status) => switch (status) {
        SyncStatus.syncing => Icons.sync,
        SyncStatus.synced => Icons.cloud_done_outlined,
        SyncStatus.offline => Icons.cloud_off_outlined,
        SyncStatus.waitingForWifi => Icons.wifi_off_outlined,
        SyncStatus.authRequired => Icons.lock_reset,
        SyncStatus.error => Icons.error_outline,
        SyncStatus.idle => Icons.cloud_queue_outlined,
      };

  Color _statusColor(SyncStatus status) => switch (status) {
        SyncStatus.synced => Colors.green.shade700,
        SyncStatus.waitingForWifi => Colors.amber.shade800,
        SyncStatus.authRequired || SyncStatus.error => Colors.orange.shade800,
        _ => Colors.blueGrey,
      };

  String _statusLabel(SyncState state) => switch (state.status) {
        SyncStatus.idle => 'Modo 100% offline (nenhuma nuvem conectada)',
        SyncStatus.syncing => 'Sincronizando deltas…',
        SyncStatus.synced =>
          'Sincronizado (${state.lastPushedCount} enviados, ${state.lastMergedCount} mesclados)',
        SyncStatus.offline => 'Sem rede — fila offline preservada',
        SyncStatus.waitingForWifi => 'Aguardando Wi-Fi para sincronizar',
        SyncStatus.authRequired => 'Sessão expirada — reconecte sua conta',
        SyncStatus.error =>
          'Falha temporária (tentativa #${state.consecutiveFailures})',
      };
}

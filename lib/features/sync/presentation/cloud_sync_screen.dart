import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../core/network/oauth2_pkce_client.dart';
import '../application/sync_engine.dart';
import '../domain/cloud_storage_provider.dart';

/// Cloud synchronization configuration & status screen (Google Drive, OneDrive, Dropbox).
class CloudSyncScreen extends ConsumerWidget {
  const CloudSyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeType = ref.watch(activeCloudProviderTypeProvider);
    final pendingCount = ref.watch(pendingCloudSyncCountProvider).value ?? 0;
    final syncState = ref.watch(syncStateProvider).value ?? const SyncState.idle();
    final engine = ref.watch(syncEngineProvider);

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
                  FilledButton.icon(
                    onPressed: activeType == null ||
                            syncState.status == SyncStatus.syncing
                        ? null
                        : () => unawaited(engine.syncNow()),
                    icon: const Icon(Icons.sync),
                    label: const Text('Sincronizar agora'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Provedores compatíveis (OAuth 2.0 PKCE + Keystore/Keychain)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          for (final type in CloudProviderType.values)
            Card(
              child: ListTile(
                leading: Icon(_providerIcon(type)),
                title: Text(type.label),
                subtitle: Text(type.storageScopeLabel),
                trailing: activeType == type
                    ? TextButton(
                        onPressed: () {
                          ref
                              .read(activeCloudProviderTypeProvider.notifier)
                              .select(null);
                          unawaited(
                            ref.read(oauth2PkceClientProvider).disconnect(type.id),
                          );
                        },
                        child: const Text('Desconectar'),
                      )
                    : FilledButton.tonal(
                        onPressed: () {
                          ref
                              .read(activeCloudProviderTypeProvider.notifier)
                              .select(type);
                          final pkce = PkcePair.generate();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${type.label} selecionado (PKCE S256 pronto: '
                                '${pkce.codeChallenge.substring(0, 8)}…).',
                              ),
                            ),
                          );
                        },
                        child: const Text('Conectar'),
                      ),
              ),
            ),
        ],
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
        SyncStatus.authRequired => Icons.lock_reset,
        SyncStatus.error => Icons.error_outline,
        SyncStatus.idle => Icons.cloud_queue_outlined,
      };

  Color _statusColor(SyncStatus status) => switch (status) {
        SyncStatus.synced => Colors.green.shade700,
        SyncStatus.authRequired || SyncStatus.error => Colors.orange.shade800,
        _ => Colors.blueGrey,
      };

  String _statusLabel(SyncState state) => switch (state.status) {
        SyncStatus.idle => 'Modo 100% offline (nenhuma nuvem conectada)',
        SyncStatus.syncing => 'Sincronizando deltas…',
        SyncStatus.synced =>
          'Sincronizado (${state.lastPushedCount} enviados, ${state.lastMergedCount} mesclados)',
        SyncStatus.offline => 'Sem rede — fila offline preservada',
        SyncStatus.authRequired => 'Sessão expirada — reconecte sua conta',
        SyncStatus.error =>
          'Falha temporária (tentativa #${state.consecutiveFailures})',
      };
}

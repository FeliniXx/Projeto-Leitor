import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../app/theme/reading_themes.dart';
import '../../curator_search/domain/wake_word_engine.dart';
import '../../reader/domain/page_turn_mode.dart';

/// Locally persisted Settings screen covering entrance animation, offline
/// `"Hey, Curador!"` wake-word microphone control, S Pen stylus-only mode,
/// LRU cache quotas & manual cleanup, and cloud sync preferences.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({
    super.key,
    this.onOpenCloudSync,
    this.onRegenerateCovers,
    this.onReanalyzeMetadata,
  });

  final VoidCallback? onOpenCloudSync;
  final Future<int> Function()? onRegenerateCovers;
  final Future<int> Function()? onReanalyzeMetadata;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _runningCacheCleanup = false;
  String? _cacheStatusMessage;
  bool _drainingAiQueue = false;
  String? _aiStatusMessage;

  Future<void> _regenerateCoversNow() async {
    final callback = widget.onRegenerateCovers;
    if (callback == null || _runningCacheCleanup) return;
    setState(() {
      _runningCacheCleanup = true;
      _cacheStatusMessage = null;
    });
    try {
      final count = await callback();
      if (!mounted) return;
      setState(() {
        _cacheStatusMessage = count > 0
            ? '$count capa(s) atualizada(s) em alta definição.'
            : 'Nenhuma capa local encontrada para atualizar.';
      });
    } finally {
      if (mounted) setState(() => _runningCacheCleanup = false);
    }
  }

  Future<void> _reanalyzeMetadataNow() async {
    final callback = widget.onReanalyzeMetadata;
    if (callback == null || _runningCacheCleanup) return;
    setState(() {
      _runningCacheCleanup = true;
      _cacheStatusMessage = null;
    });
    try {
      final count = await callback();
      if (!mounted) return;
      setState(() {
        _cacheStatusMessage = count > 0
            ? '$count livro(s) atualizado(s) com título/autor.'
            : 'Nenhum novo autor ou título encontrado nos PDFs locais.';
      });
    } finally {
      if (mounted) setState(() => _runningCacheCleanup = false);
    }
  }

  Future<void> _drainAiQueueNow() async {
    if (_drainingAiQueue) return;
    final autoShelf = ref.read(autoShelfServiceProvider);
    if (!autoShelf.hasCloudLlm) {
      setState(() {
        _aiStatusMessage =
            'Nenhuma chave GEMINI_API_KEY configurada. Classificação 100% offline ativa.';
      });
      return;
    }

    setState(() {
      _drainingAiQueue = true;
      _aiStatusMessage = null;
    });
    try {
      final processed = await autoShelf.processPendingEnrichmentQueueAsync(
        isOnline: ref.read(networkProbeProvider),
      );
      if (!mounted) return;
      setState(() {
        _aiStatusMessage = processed > 0
            ? '$processed livro(s) enriquecido(s) com sucesso.'
            : 'Nenhum item pendente processado no momento.';
      });
    } finally {
      if (mounted) setState(() => _drainingAiQueue = false);
    }
  }

  Future<void> _enforceLruNow() async {
    if (_runningCacheCleanup) return;
    setState(() {
      _runningCacheCleanup = true;
      _cacheStatusMessage = null;
    });
    try {
      final settings = ref.read(appSettingsProvider);
      final protectedIds = ref.read(openReaderBooksProvider);
      final report = await ref.read(cacheEvictionServiceProvider).enforceQuotas(
            policy: settings.toCacheQuotaPolicy(),
            protectedBookIds: protectedIds,
          );
      if (!mounted) return;
      final mb = (report.totalFreedBytes / (1024 * 1024)).toStringAsFixed(1);
      setState(() {
        _cacheStatusMessage =
            'Política LRU aplicada: ${report.evictedTtsFiles} áudios e '
            '${report.offloadedBooks} PDFs descarregados ($mb MB liberados).';
      });
    } finally {
      if (mounted) setState(() => _runningCacheCleanup = false);
    }
  }

  Future<void> _clearTtsCacheNow() async {
    if (_runningCacheCleanup) return;
    setState(() {
      _runningCacheCleanup = true;
      _cacheStatusMessage = null;
    });
    try {
      final protectedIds = ref.read(openReaderBooksProvider);
      final report = await ref.read(cacheEvictionServiceProvider).clearTtsCache(
            protectedBookIds: protectedIds,
          );
      if (!mounted) return;
      final kb = (report.evictedTtsBytes / 1024).toStringAsFixed(0);
      setState(() {
        _cacheStatusMessage =
            'Cache TTS limpo: ${report.evictedTtsFiles} clipes removidos ($kb KB).';
      });
    } finally {
      if (mounted) setState(() => _runningCacheCleanup = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final engine = ref.watch(wakeWordEngineProvider);
    final wakeStateAsync = ref.watch(wakeWordStateProvider);
    final currentWakeState = wakeStateAsync.asData?.value ?? engine.state;
    final micActive =
        settings.enableWakeWord && engine.isMicrophoneActive;

    return Scaffold(
      key: const ValueKey('settings-screen'),
      appBar: AppBar(
        title: const Text('Configurações'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionHeader('Experiência da Biblioteca'),
          Card(
            color: AppPalettes.warmWoodLight,
            child: Column(
              children: [
                SwitchListTile(
                  key: const ValueKey('toggle-entrance-animation'),
                  title: const Text('Animação de entrada das portas'),
                  subtitle: const Text(
                    'Abertura leve da biblioteca (<1,5s) ao iniciar. Toque na tela para pular.',
                  ),
                  value: settings.enableEntranceAnimation,
                  onChanged: (v) => unawaited(notifier.setEntranceAnimation(v)),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  key: const ValueKey('toggle-wake-word'),
                  title: const Text('Escuta offline "$kCuratorWakePhrase"'),
                  subtitle: Text(
                    micActive && currentWakeState == WakeWordState.listening
                        ? 'Microfone ativo em primeiro plano (100% offline).'
                        : currentWakeState == WakeWordState.permissionDenied
                            ? 'Permissão de microfone negada. Ative o microfone nas configurações do sistema para usar "$kCuratorWakePhrase".'
                            : settings.enableWakeWord &&
                                    currentWakeState == WakeWordState.unavailable
                                ? 'Escuta ativada (motor nativo indisponível neste dispositivo).'
                                : 'Microfone desligado — nenhuma escuta contínua ativa.',
                  ),
                  value: settings.enableWakeWord,
                  onChanged: (v) => unawaited(notifier.setWakeWordEnabled(v)),
                ),
                if (currentWakeState == WakeWordState.permissionDenied)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: TextButton.icon(
                        key: const ValueKey('btn-open-mic-settings'),
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Abrir permissões do app'),
                        onPressed: () {
                          final source = ref.read(speechFrameSourceProvider);
                          if (source is PermissionAwareSpeechFrameSource) {
                            unawaited(source.openAppSettings());
                          }
                        },
                      ),
                    ),
                  ),
                const Divider(height: 1),
                SwitchListTile(
                  key: const ValueKey('toggle-curator-voice'),
                  title: const Text('Saudação em áudio do Curador'),
                  subtitle: const Text(
                    'Pronunciar "$kCuratorGreeting" ao acionar o Curador.',
                  ),
                  value: settings.curatorSpokenGreeting,
                  onChanged: (v) =>
                      unawaited(notifier.setCuratorSpokenGreeting(v)),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey('btn-reset-reader-guide'),
                  leading: const Icon(Icons.help_outline_rounded),
                  title: const Text('Rever guia de leitura'),
                  subtitle: const Text(
                    'Exibe novamente as dicas na próxima abertura de livro.',
                  ),
                  onTap: () {
                    unawaited(notifier.resetReaderGuide());
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Guia de leitura reativado para a próxima abertura.',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SectionHeader('Leitor PDF & S Pen'),
          Card(
            color: AppPalettes.warmWoodLight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  key: const ValueKey('toggle-stylus-only'),
                  title: const Text('Modo somente caneta (S Pen) para anotar'),
                  subtitle: const Text(
                    'Ignora toques de dedo/palma durante escrita e destaque magnético.',
                  ),
                  value: settings.stylusOnlyAnnotation,
                  onChanged: (v) =>
                      unawaited(notifier.setStylusOnlyAnnotation(v)),
                ),
                const Divider(height: 1),
                Padding(
                  key: const ValueKey('settings-page-turn-section'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Transição de página',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final mode in PageTurnMode.values)
                            ChoiceChip(
                              key: ValueKey(
                                'chip-page-turn-${mode.storageValue}',
                              ),
                              label: Text(mode.shortLabel),
                              selected: settings.pageTurnMode == mode,
                              onSelected: (_) =>
                                  unawaited(notifier.setPageTurnMode(mode)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        settings.pageTurnMode.description,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SectionHeader('Armazenamento & Cache LRU'),
          Card(
            color: AppPalettes.warmWoodLight,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Limite de cache TTS: ${settings.maxTtsCacheMb} MB',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Slider(
                    key: const ValueKey('slider-tts-cache-mb'),
                    value: settings.maxTtsCacheMb.toDouble(),
                    min: 50,
                    max: 1000,
                    divisions: 19,
                    label: '${settings.maxTtsCacheMb} MB',
                    onChanged: (v) =>
                        unawaited(notifier.setMaxTtsCacheMb(v.round())),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Limite de cache de PDFs locais: ${settings.maxPdfVaultMb} MB',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Slider(
                    key: const ValueKey('slider-pdf-vault-mb'),
                    value: settings.maxPdfVaultMb.toDouble(),
                    min: 256,
                    max: 8192,
                    divisions: 31,
                    label: '${settings.maxPdfVaultMb} MB',
                    onChanged: (v) =>
                        unawaited(notifier.setMaxPdfVaultMb(v.round())),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('btn-apply-lru'),
                        onPressed:
                            _runningCacheCleanup ? null : _enforceLruNow,
                        icon: const Icon(Icons.cleaning_services_outlined),
                        label: const Text('Aplicar política LRU agora'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('btn-clear-tts-cache'),
                        onPressed:
                            _runningCacheCleanup ? null : _clearTtsCacheNow,
                        icon: const Icon(Icons.audio_file_outlined),
                        label: const Text('Limpar cache de áudio TTS'),
                      ),
                      if (widget.onRegenerateCovers != null)
                        OutlinedButton.icon(
                          key: const ValueKey('btn-regenerate-covers'),
                          onPressed: _runningCacheCleanup
                              ? null
                              : _regenerateCoversNow,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Atualizar capas em alta definição'),
                        ),
                      if (widget.onReanalyzeMetadata != null)
                        OutlinedButton.icon(
                          key: const ValueKey('btn-reanalyze-metadata'),
                          onPressed: _runningCacheCleanup
                              ? null
                              : _reanalyzeMetadataNow,
                          icon: const Icon(Icons.manage_search_outlined),
                          label: const Text('Reanalisar autores e títulos'),
                        ),
                    ],
                  ),
                  if (_cacheStatusMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _cacheStatusMessage!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const _SectionHeader('Sincronização em Nuvem'),
          Card(
            color: AppPalettes.warmWoodLight,
            child: Column(
              children: [
                SwitchListTile(
                  key: const ValueKey('toggle-auto-sync'),
                  title: const Text('Sincronização automática de deltas'),
                  subtitle: const Text(
                    'Envia progresso, marcadores, post-its e traços S Pen em segundo plano.',
                  ),
                  value: settings.autoSyncEnabled,
                  onChanged: (v) => unawaited(notifier.setAutoSyncEnabled(v)),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  key: const ValueKey('toggle-sync-wifi'),
                  title: const Text('Sincronizar PDFs apenas via Wi-Fi'),
                  subtitle: const Text(
                    'Economiza dados móveis em downloads pesados da biblioteca pessoal.',
                  ),
                  value: settings.autoSyncOnWifiOnly,
                  onChanged: settings.autoSyncEnabled
                      ? (v) => unawaited(notifier.setAutoSyncOnWifiOnly(v))
                      : null,
                ),
                if (widget.onOpenCloudSync != null) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.cloud_sync_outlined),
                    title: const Text('Gerenciar Drive, OneDrive e Dropbox'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: widget.onOpenCloudSync,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SectionHeader('IA & OCR On-Device'),
          Card(
            color: AppPalettes.warmWoodLight,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Builder(
                builder: (context) {
                  final pendingAsync = ref.watch(pendingAiEnrichmentCountProvider);
                  final pendingCount = pendingAsync.asData?.value ?? 0;
                  final hasCloud = ref.watch(autoShelfServiceProvider).hasCloudLlm;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.document_scanner_outlined),
                        title: Text('OCR Offline On-Device (ML Kit / Vision)'),
                        subtitle: Text(
                          'Extrai texto de PDFs escaneados para busca, TTS e marca-texto S Pen.',
                        ),
                      ),
                      const Divider(height: 1),
                      const SizedBox(height: 8),
                      Text(
                        'Fila de enriquecimento IA: $pendingCount '
                        '${pendingCount == 1 ? 'pendente' : 'pendentes'}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasCloud
                            ? 'Gemini configurado — refina tags e prateleiras automaticamente ao retomar o app.'
                            : 'Modo 100% offline — configure --dart-define=GEMINI_API_KEY para refinar na nuvem.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const ValueKey('btn-drain-ai-queue'),
                        onPressed: _drainingAiQueue ? null : _drainAiQueueNow,
                        icon: _drainingAiQueue
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.auto_fix_high_outlined),
                        label: const Text('Processar fila IA agora'),
                      ),
                      if (_aiStatusMessage != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _aiStatusMessage!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 0.9,
              fontWeight: FontWeight.w700,
              color: AppPalettes.inkPrimary.withValues(alpha: 0.7),
            ),
      ),
    );
  }
}

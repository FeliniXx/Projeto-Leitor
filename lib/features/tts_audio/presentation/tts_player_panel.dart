import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../domain/tts_orchestrator.dart';
import '../domain/tts_page_content.dart';

/// Read-aloud controls: play/pause, skip, speed, voice (system vs cloned) and
/// the audio source of the current sentence. Drives the page highlight and
/// auto-advances to the next page when a page finishes.
class TtsPlayerPanel extends ConsumerStatefulWidget {
  const TtsPlayerPanel({
    super.key,
    required this.bookId,
    required this.bookTitle,
    required this.currentPage,
    required this.totalPages,
    required this.loader,
    required this.onPageChanged,
    required this.onClose,
  });

  final String bookId;
  final String bookTitle;
  final int currentPage;
  final int totalPages;
  final TtsPageContentLoader loader;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onClose;

  @override
  ConsumerState<TtsPlayerPanel> createState() => _TtsPlayerPanelState();
}

class _TtsPlayerPanelState extends ConsumerState<TtsPlayerPanel> {
  late final TtsOrchestrator _orchestrator;
  TtsPageContent? _content;
  int _runToken = 0;
  int? _lastSyncedTtsPage;
  int? _lastSyncedTtsSegment;

  @override
  void initState() {
    super.initState();
    _orchestrator = ref.read(ttsOrchestratorProvider);
  }

  @override
  void dispose() {
    _runToken++;
    unawaited(_orchestrator.stop());
    super.dispose();
  }

  TtsVoiceSelection _voiceSelection() {
    final settings = ref.read(ttsSettingsProvider);
    final cfg = ref.read(voiceCloneConfigProvider);
    if (settings.useClonedVoice && cfg != null && cfg.voiceId.isNotEmpty) {
      return TtsVoiceSelection.cloned(
        voiceId: cfg.voiceId,
        speed: settings.speed,
      );
    }
    return TtsVoiceSelection.native(speed: settings.speed);
  }

  Future<void> _playFrom(int startPage) async {
    final token = ++_runToken;
    var page = startPage;
    var emptyPages = 0;

    while (mounted && token == _runToken && page <= widget.totalPages) {
      final content = await widget.loader(page);
      if (!mounted || token != _runToken) return;

      if (content == null || content.segments.isEmpty) {
        // Image-only / blank page: skip, but don't scan the whole book silently.
        if (++emptyPages >= 3) {
          _showMessage('Sem texto narrável nas próximas páginas.');
          return;
        }
        page++;
        continue;
      }
      emptyPages = 0;

      _content = content;
      widget.onPageChanged(page);
      await _orchestrator.play(
        bookId: widget.bookId,
        pageNumber: page,
        segments: content.segments,
        voice: _voiceSelection(),
        title: widget.bookTitle,
      );
      if (!mounted || token != _runToken) return;
      if (_orchestrator.state.status != TtsPlaybackStatus.completed) return;
      page++;
    }

    if (mounted && token == _runToken) {
      ref.read(ttsHighlightProvider.notifier).set(null);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _syncHighlight(TtsPlaybackState state) {
    final notifier = ref.read(ttsHighlightProvider.notifier);
    final content = _content;
    if (state.status == TtsPlaybackStatus.idle ||
        state.status == TtsPlaybackStatus.error) {
      notifier.set(null);
      if (state.status == TtsPlaybackStatus.error && state.message != null) {
        _showMessage(state.message!);
      }
      return;
    }
    if (content == null ||
        !state.isActive ||
        state.segmentIndex >= content.segments.length) {
      return;
    }
    final rects = content.highlightRectsFor(content.segments[state.segmentIndex]);
    notifier.set(
      TtsHighlight(
        bookId: widget.bookId,
        pageNumber: content.pageNumber,
        rects: rects,
      ),
    );
    if (_lastSyncedTtsPage != content.pageNumber ||
        _lastSyncedTtsSegment != state.segmentIndex) {
      _lastSyncedTtsPage = content.pageNumber;
      _lastSyncedTtsSegment = state.segmentIndex;
      unawaited(
        ref
            .read(booksDaoProvider)
            .updateTtsSyncPosition(
              bookId: widget.bookId,
              lastTtsPage: content.pageNumber,
              lastTtsSegmentIndex: state.segmentIndex,
            )
            .catchError((Object _) {}),
      );
    }
  }

  Future<void> _togglePlay(TtsPlaybackState state) async {
    switch (state.status) {
      case TtsPlaybackStatus.playing:
        await _orchestrator.pause();
      case TtsPlaybackStatus.paused:
        await _orchestrator.resume();
      case _:
        unawaited(_playFrom(widget.currentPage));
    }
  }

  Future<void> _configureVoice() async {
    final current = ref.read(voiceCloneConfigProvider);
    final keyCtrl = TextEditingController(text: current?.apiKey ?? '');
    final voiceCtrl = TextEditingController(text: current?.voiceId ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Voz clonada'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Chave da API'),
            ),
            TextField(
              controller: voiceCtrl,
              decoration: const InputDecoration(labelText: 'ID da voz clonada'),
            ),
            const SizedBox(height: 8),
            const Text(
              'As credenciais ficam apenas em memória nesta sessão. '
              'Trechos já narrados são reaproveitados do cache, sem nova cobrança.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      final cfg = VoiceCloneConfig(
        apiKey: keyCtrl.text.trim(),
        voiceId: voiceCtrl.text.trim(),
      );
      ref
          .read(voiceCloneConfigProvider.notifier)
          .set(cfg.apiKey.isEmpty || cfg.voiceId.isEmpty ? null : cfg);
      if (ref.read(voiceCloneConfigProvider) != null) {
        final s = ref.read(ttsSettingsProvider);
        ref
            .read(ttsSettingsProvider.notifier)
            .update(s.copyWith(useClonedVoice: true));
      }
    }
    keyCtrl.dispose();
    voiceCtrl.dispose();
  }

  String _sourceLabel(TtsAudioSource? source) => switch (source) {
        TtsAudioSource.cache => 'Cache offline · sem cobrança',
        TtsAudioSource.cloned => 'Voz clonada · sintetizado agora',
        TtsAudioSource.native => 'Voz do sistema · offline',
        null => '',
      };

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<TtsPlaybackState>>(ttsPlaybackStateProvider,
        (_, next) => next.whenData(_syncHighlight));

    final state = ref.watch(ttsPlaybackStateProvider).value ??
        const TtsPlaybackState.idle();
    final settings = ref.watch(ttsSettingsProvider);
    final cloneCfg = ref.watch(voiceCloneConfigProvider);
    final playing = state.status == TtsPlaybackStatus.playing ||
        state.status == TtsPlaybackStatus.loading;

    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(18),
      color: const Color(0xFFFAF6EE).withValues(alpha: 0.97),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.headphones_rounded, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    state.isActive
                        ? 'Trecho ${state.segmentIndex + 1}/${state.segmentCount}'
                            ' · ${_sourceLabel(state.source)}'
                        : 'Ouvir página ${widget.currentPage}',
                    style: Theme.of(context).textTheme.labelLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Fechar',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: widget.onClose,
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Trecho anterior',
                  onPressed: state.isActive ? _orchestrator.skipPrevious : null,
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                IconButton.filled(
                  tooltip: playing ? 'Pausar' : 'Ouvir',
                  onPressed: () => _togglePlay(state),
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                ),
                IconButton(
                  tooltip: 'Próximo trecho',
                  onPressed: state.isActive ? _orchestrator.skipNext : null,
                  icon: const Icon(Icons.skip_next_rounded),
                ),
                IconButton(
                  tooltip: 'Parar',
                  onPressed: state.isActive
                      ? () {
                          _runToken++;
                          unawaited(_orchestrator.stop());
                        }
                      : null,
                  icon: const Icon(Icons.stop_rounded),
                ),
                const Spacer(),
                PopupMenuButton<double>(
                  tooltip: 'Velocidade',
                  initialValue: settings.speed,
                  onSelected: (v) => ref
                      .read(ttsSettingsProvider.notifier)
                      .update(settings.copyWith(speed: v)),
                  itemBuilder: (_) => [
                    for (final v in const [0.8, 1.0, 1.25, 1.5])
                      PopupMenuItem(value: v, child: Text('${v}x')),
                  ],
                  child: Chip(
                    label: Text('${settings.speed}x'),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const SizedBox(width: 4),
                ChoiceChip(
                  label: const Text('Clonada'),
                  selected: settings.useClonedVoice && cloneCfg != null,
                  visualDensity: VisualDensity.compact,
                  onSelected: (sel) {
                    if (cloneCfg == null) {
                      unawaited(_configureVoice());
                      return;
                    }
                    ref
                        .read(ttsSettingsProvider.notifier)
                        .update(settings.copyWith(useClonedVoice: sel));
                  },
                ),
                IconButton(
                  tooltip: 'Configurar voz clonada',
                  icon: const Icon(Icons.settings_voice_outlined, size: 20),
                  onPressed: _configureVoice,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

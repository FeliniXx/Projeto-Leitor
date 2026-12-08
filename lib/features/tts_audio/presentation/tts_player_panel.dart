import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../core/database/daos/books_dao.dart';
import '../domain/tts_orchestrator.dart';
import '../domain/tts_page_content.dart';

/// Read-aloud controls: play/pause, skip, speed, book language lock, voice
/// (system vs cloned), 1-tap quick highlight/sticky-note capture, and debounced
/// bidirectional visual↔audio progress sync with gapless page turns.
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
    this.preferredLanguage,
    this.initialTtsPage,
    this.initialTtsSegmentIndex,
    this.onLanguageChanged,
    this.onHighlightCurrentSegment,
    this.onCreateStickyForCurrentSegment,
    this.syncDebounceDuration = const Duration(milliseconds: 500),
  });

  final String bookId;
  final String bookTitle;
  final int currentPage;
  final int totalPages;
  final TtsPageContentLoader loader;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onClose;
  final String? preferredLanguage;
  final int? initialTtsPage;
  final int? initialTtsSegmentIndex;
  final ValueChanged<String?>? onLanguageChanged;
  final Future<void> Function(
    int pageNumber,
    List<Rect> rects,
    String extractedText,
  )? onHighlightCurrentSegment;
  final Future<void> Function(
    int pageNumber,
    List<Rect> rects,
    String excerpt,
  )? onCreateStickyForCurrentSegment;
  final Duration syncDebounceDuration;

  @override
  ConsumerState<TtsPlayerPanel> createState() => _TtsPlayerPanelState();
}

class _TtsPlayerPanelState extends ConsumerState<TtsPlayerPanel> {
  static const List<(String?, String)> _languageOptions = [
    (null, 'Auto'),
    ('pt-BR', 'PT-BR'),
    ('en-US', 'EN-US'),
    ('es-ES', 'ES-ES'),
  ];

  late final TtsOrchestrator _orchestrator;
  late final BooksDao _booksDao;
  late final TtsHighlightNotifier _highlightNotifier;
  TtsPageContent? _content;
  int _runToken = 0;
  String? _selectedLanguage;
  Timer? _syncDebounce;
  int? _pendingSyncPage;
  int? _pendingSyncSegment;
  int? _lastFlushedPage;
  int? _lastFlushedSegment;

  @override
  void initState() {
    super.initState();
    _orchestrator = ref.read(ttsOrchestratorProvider);
    _booksDao = ref.read(booksDaoProvider);
    _highlightNotifier = ref.read(ttsHighlightProvider.notifier);
    _selectedLanguage = widget.preferredLanguage;
  }

  @override
  void didUpdateWidget(covariant TtsPlayerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preferredLanguage != widget.preferredLanguage) {
      _selectedLanguage = widget.preferredLanguage;
    }
  }

  @override
  void dispose() {
    _runToken++;
    _syncDebounce?.cancel();
    _flushPendingSync();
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
        language: _selectedLanguage,
      );
    }
    return TtsVoiceSelection.native(
      speed: settings.speed,
      language: _selectedLanguage,
    );
  }

  Future<void> _playFrom(int startPage) async {
    final token = ++_runToken;
    final resumeSegment = (widget.initialTtsPage == startPage &&
            widget.initialTtsSegmentIndex != null)
        ? widget.initialTtsSegmentIndex!
        : 0;

    await _orchestrator.playContinuous(
      bookId: widget.bookId,
      startPage: startPage,
      totalPages: widget.totalPages,
      loader: widget.loader,
      voice: _voiceSelection(),
      startSegmentIndex: resumeSegment,
      title: widget.bookTitle,
      onPageLoaded: (content) {
        if (!mounted || token != _runToken) return;
        _content = content;
        widget.onPageChanged(content.pageNumber);
      },
    );
    if (!mounted || token != _runToken) return;

    final endMessage = _orchestrator.state.message;
    if (endMessage != null &&
        _orchestrator.state.status == TtsPlaybackStatus.completed) {
      _showMessage(endMessage);
    }
    if (_orchestrator.state.status == TtsPlaybackStatus.completed) {
      _highlightNotifier.set(null);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _syncHighlight(TtsPlaybackState state) {
    final content = _orchestrator.currentPageContent ?? _content;
    if (state.status == TtsPlaybackStatus.idle ||
        state.status == TtsPlaybackStatus.error) {
      _highlightNotifier.set(null);
      _flushPendingSync();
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
    _highlightNotifier.set(
      TtsHighlight(
        bookId: widget.bookId,
        pageNumber: content.pageNumber,
        rects: rects,
      ),
    );
    _scheduleSyncPosition(content.pageNumber, state.segmentIndex);
  }

  void _scheduleSyncPosition(int page, int segmentIndex) {
    if (_pendingSyncPage == page && _pendingSyncSegment == segmentIndex) return;
    _pendingSyncPage = page;
    _pendingSyncSegment = segmentIndex;
    _syncDebounce?.cancel();
    _syncDebounce = Timer(widget.syncDebounceDuration, _flushPendingSync);
  }

  void _flushPendingSync() {
    final page = _pendingSyncPage;
    final seg = _pendingSyncSegment;
    if (page == null || seg == null) return;
    if (_lastFlushedPage == page && _lastFlushedSegment == seg) return;
    _lastFlushedPage = page;
    _lastFlushedSegment = seg;
    unawaited(
      _booksDao
          .updateTtsSyncPosition(
            bookId: widget.bookId,
            lastTtsPage: page,
            lastTtsSegmentIndex: seg,
          )
          .catchError((Object _) {}),
    );
  }

  ({int page, List<Rect> rects, String text})? _resolveActivePassage(
    TtsPlaybackState state,
  ) {
    final content = _orchestrator.currentPageContent ?? _content;
    if (content == null || state.segmentIndex >= content.segments.length) {
      return null;
    }
    final seg = content.segments[state.segmentIndex];
    final rects = content.highlightRectsFor(seg);
    return (page: content.pageNumber, rects: rects, text: seg.text);
  }

  Future<void> _highlightCurrent(TtsPlaybackState state) async {
    final cb = widget.onHighlightCurrentSegment;
    if (cb == null) return;
    final passage = _resolveActivePassage(state);
    if (passage == null || passage.rects.isEmpty) {
      _showMessage('Sem coordenadas disponíveis para destacar este trecho.');
      return;
    }
    await cb(passage.page, passage.rects, passage.text);
    _showMessage('Trecho narrado destacado.');
  }

  Future<void> _createStickyForCurrent(TtsPlaybackState state) async {
    final cb = widget.onCreateStickyForCurrentSegment;
    if (cb == null) return;
    final passage = _resolveActivePassage(state);
    if (passage == null) return;
    await cb(passage.page, passage.rects, passage.text);
    _showMessage('Post-it criado no trecho narrado.');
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
    final currentLangLabel = _languageOptions
        .firstWhere(
          (e) => e.$1 == _selectedLanguage,
          orElse: () => (null, _selectedLanguage ?? 'Auto'),
        )
        .$2;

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
                if (widget.onHighlightCurrentSegment != null)
                  IconButton(
                    tooltip: 'Destacar trecho narrado',
                    icon: const Icon(Icons.highlight_rounded, size: 19),
                    onPressed:
                        state.isActive ? () => _highlightCurrent(state) : null,
                  ),
                if (widget.onCreateStickyForCurrentSegment != null)
                  IconButton(
                    tooltip: 'Criar post-it do trecho narrado',
                    icon: const Icon(Icons.sticky_note_2_outlined, size: 19),
                    onPressed: state.isActive
                        ? () => _createStickyForCurrent(state)
                        : null,
                  ),
                IconButton(
                  tooltip: 'Fechar',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: widget.onClose,
                ),
              ],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Trecho anterior',
                    onPressed:
                        state.isActive ? _orchestrator.skipPrevious : null,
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
                  const SizedBox(width: 6),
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
                  PopupMenuButton<String?>(
                    tooltip: 'Trava de idioma do livro',
                    initialValue: _selectedLanguage,
                    onSelected: (lang) {
                      setState(() => _selectedLanguage = lang);
                      widget.onLanguageChanged?.call(lang);
                    },
                    itemBuilder: (_) => [
                      for (final opt in _languageOptions)
                        PopupMenuItem<String?>(
                          value: opt.$1,
                          child: Text(
                            opt.$1 == null
                                ? 'Idioma automático (pt-BR)'
                                : 'Travar em ${opt.$2}',
                          ),
                        ),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.language_rounded, size: 15),
                      label: Text(currentLangLabel),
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
            ),
          ],
        ),
      ),
    );
  }
}

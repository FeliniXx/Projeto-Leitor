import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../app/di/core_providers.dart';
import '../../../app/theme/reading_themes.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../ai_indexing/data/pdfrx_page_text_extractor.dart';
import '../../annotations/data/pdfrx_text_line_adapter.dart';
import '../../annotations/domain/text_line_index.dart';
import '../../sync/application/cloud_pdf_transfer_service.dart';
import '../../tts_audio/data/pdfrx_tts_content_loader.dart';
import '../application/reader_controller.dart';
import '../data/pdfrx_toc_loader.dart';
import '../domain/page_turn_mode.dart';
import '../domain/pdf_toc_extractor.dart';
import '../domain/reader_pane_state.dart';
import '../application/reader_voice_channel.dart';
import 'widgets/reader_curator_sheet.dart';
import 'widgets/page_curl_viewport.dart';
import 'widgets/pdf_viewport_layer.dart';
import 'widgets/reader_chrome.dart';
import 'widgets/reader_guide_overlay.dart';
import 'widgets/reader_navigation_sheet.dart';
import 'widgets/toc_bottom_sheet.dart';
import 'widgets/word_lookup_sheet.dart';

/// Physical-book PDF reader coordinating [ReaderController], [PdfViewportLayer],
/// and [ReaderChrome]. Supports standalone full-screen mode or multi-document
/// [embedded] split-screen mode with isolated per-pane Riverpod state.
class BookReaderScreen extends ConsumerStatefulWidget {
  const BookReaderScreen({
    super.key,
    required this.item,
    this.initialPage,
    this.paneId = 'primary',
    this.embedded = false,
    this.onClosePane,
  });

  final BookWithProgress item;
  final int? initialPage;
  final String paneId;
  final bool embedded;
  final VoidCallback? onClosePane;

  @override
  ConsumerState<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends ConsumerState<BookReaderScreen>
    with WidgetsBindingObserver {
  final TransformationController _zoomController = TransformationController();
  final PageCurlController _pageCurlController = PageCurlController();
  final Map<int, Future<TextLineIndex>> _lineIndexCache = {};

  late final ReaderPaneKey _paneKey;
  late final ProviderSubscription<ReaderController> _controllerSub;
  late final ReaderController _controller;
  late final OpenReaderBooksNotifier _openBooksNotifier;
  late final TtsHighlightNotifier _highlightNotifier;
  PdfDocument? _cachedDocument;
  PdfDocument? _outlineLoadedDoc;
  PageController? _pageController;
  bool? _lastIsDoublePage;
  bool? _lastSplitMode;
  PageTurnMode? _lastPageTurnMode;
  String? _restoredPdfPath;
  bool _downloadingPdf = false;
  bool _waitingForWifi = false;
  String? _downloadMessage;
  bool _showReadingGuide = false;
  ExtractedTocResult _tocResult = const ExtractedTocResult();
  bool _loadingToc = false;
  PdfDocument? _document;
  late final ReaderVoiceChannel _voice;
  StreamSubscription<String>? _voiceSub;
  bool _curatorOpen = false;

  @override
  void initState() {
    super.initState();
    _paneKey = ReaderPaneKey(
      paneId: widget.paneId,
      bookId: widget.item.book.id,
      initialPage: widget.initialPage ?? widget.item.progress?.currentPage ?? 1,
      initialTotalPages: widget.item.book.pageCount,
      initialTtsLanguage: widget.item.book.preferredTtsLanguage,
      initialTtsPage: widget.item.progress?.lastTtsPage,
      initialTtsSegmentIndex: widget.item.progress?.lastTtsSegmentIndex,
    );
    _controllerSub = ref.listenManual<ReaderController>(
      readerControllerProvider(_paneKey),
      (_, __) {},
    );
    _controller = _controllerSub.read();
    _openBooksNotifier = ref.read(openReaderBooksProvider.notifier);
    _highlightNotifier = ref.read(ttsHighlightProvider.notifier);
    unawaited(
      Future<void>.microtask(
        () => _openBooksNotifier.register(widget.item.book.id),
      ),
    );
    _zoomController.addListener(_onZoomChanged);

    // "Ei, Curador, ..." while reading: the question is about this book.
    _voice = ref.read(readerVoiceChannelProvider);
    if (!widget.embedded) {
      _voice.attach();
      _voiceSub = _voice.questions.listen(
        (question) => _openCurator(initialQuestion: question),
      );
    }

    if (!widget.embedded) {
      WidgetsBinding.instance.addObserver(this);
      _controller.addListener(_syncSystemUi);
      _showReadingGuide =
          ref.read(appSettingsProvider).shouldShowReaderGuide(DateTime.now());
      unawaited(ref.read(appSettingsProvider.notifier).recordReaderOpened());
      _syncSystemUi();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.embedded && state == AppLifecycleState.resumed) {
      _syncSystemUi();
    }
  }

  void _syncSystemUi() {
    if (widget.embedded || !mounted) return;
    final showBars = _controller.showOverlay || _showReadingGuide;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        showBars ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
      ),
    );
  }

  void _dismissReadingGuide() {
    if (!_showReadingGuide) return;
    setState(() => _showReadingGuide = false);
    unawaited(ref.read(appSettingsProvider.notifier).markReaderGuideSeen());
    _syncSystemUi();
  }

  @override
  void dispose() {
    if (!widget.embedded) {
      _voice.detach();
      unawaited(_voiceSub?.cancel());
      _controller.removeListener(_syncSystemUi);
      WidgetsBinding.instance.removeObserver(this);
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    _zoomController.removeListener(_onZoomChanged);
    _pageController?.dispose();
    _zoomController.dispose();
    final bookId = widget.item.book.id;
    unawaited(
      Future<void>.microtask(() {
        _openBooksNotifier.unregister(bookId);
        _highlightNotifier.set(null);
      }),
    );
    _controllerSub.close();
    super.dispose();
  }

  void _onZoomChanged() {
    _controller.updateZoom(_zoomController.value.getMaxScaleOnAxis());
  }

  Future<TextLineIndex> _lineIndexForPage(
      PdfDocument document, int pageNumber) {
    if (!identical(_cachedDocument, document)) {
      _cachedDocument = document;
      _lineIndexCache.clear();
    }
    return _lineIndexCache.putIfAbsent(pageNumber, () async {
      try {
        final page = document.pages[pageNumber - 1];
        final pageText = await page.loadStructuredText(ensureLoaded: true);
        final index = PdfrxTextLineAdapter.buildIndex(pageText);
        if (index.lines.isNotEmpty) return index;

        final pngBytes = await renderPdfPagePngForOcr(page);
        if (pngBytes == null || pngBytes.isEmpty) return index;
        final ocrResult = await ref
            .read(ocrTextRecognizerProvider)
            .recognizePngBytes(pngBytes);
        if (ocrResult.isEmpty) return index;
        return ocrResult.toTextLineIndex(
          pageWidth: page.width,
          pageHeight: page.height,
        );
      } catch (_) {
        return TextLineIndex(fragments: const []);
      }
    });
  }

  void _ensureOutlineLoaded(PdfDocument document, {bool forceRefresh = false}) {
    if (!forceRefresh && identical(_outlineLoadedDoc, document)) return;
    _outlineLoadedDoc = document;
    unawaited(_loadTocAsync(document, forceRefresh: forceRefresh));
  }

  Future<void> _loadTocAsync(
    PdfDocument document, {
    bool forceRefresh = false,
  }) async {
    if (mounted) {
      setState(() => _loadingToc = true);
    }
    try {
      final result = await PdfrxTocLoader.load(
        document: document,
        fileHash: widget.item.book.fileHash,
        cacheStore: ref.read(tocCacheStoreProvider),
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _tocResult = result;
        _loadingToc = false;
      });
      _controller.setOutline(result.entries);
    } catch (_) {
      if (mounted) {
        setState(() => _loadingToc = false);
      }
    }
  }

  void _syncPageController({
    required int totalPages,
    required bool isDoublePage,
    required PageTurnMode pageTurnMode,
  }) {
    final splitMode = _controller.cropConfig.value.splitDoubleScannedPages;
    final targetSpread = _controller.computeSpreadIndexForPage(
      _controller.currentPage,
      isDoublePage: isDoublePage,
    );

    if (_pageController == null) {
      _pageController = PageController(initialPage: targetSpread);
      _lastIsDoublePage = isDoublePage;
      _lastSplitMode = splitMode;
      _lastPageTurnMode = pageTurnMode;
      return;
    }

    if (_lastPageTurnMode != pageTurnMode) {
      _lastPageTurnMode = pageTurnMode;
      _lastIsDoublePage = isDoublePage;
      _lastSplitMode = splitMode;
      if (pageTurnMode == PageTurnMode.curl) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _pageCurlController.jumpToSpread(targetSpread);
          }
        });
      } else {
        final previous = _pageController;
        _pageController = PageController(initialPage: targetSpread);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          previous?.dispose();
        });
      }
      return;
    }

    // Re-align spread index on tablet rotation, double-page toggle, or scan split.
    if (_lastIsDoublePage != isDoublePage || _lastSplitMode != splitMode) {
      _lastIsDoublePage = isDoublePage;
      _lastSplitMode = splitMode;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (pageTurnMode == PageTurnMode.curl) {
          _pageCurlController.jumpToSpread(targetSpread);
        } else if (_pageController?.hasClients == true) {
          _pageController!.jumpToPage(targetSpread);
        }
      });
    }
  }

  void _jumpToPage(
    int pageNumber, {
    required bool isDoublePage,
    String? jumpSource,
  }) {
    if (jumpSource != null) {
      _controller.recordJump(
        fromPage: _controller.currentPage,
        toPage: pageNumber,
        source: jumpSource,
      );
    }
    final spreadIndex = _controller.computeSpreadIndexForPage(
      pageNumber,
      isDoublePage: isDoublePage,
    );
    _zoomController.value = Matrix4.identity();
    _controller.setCurrentPage(pageNumber);

    final mode = _controller.pageTurnMode;
    if (mode == PageTurnMode.curl) {
      if (_pageCurlController.isAttached) {
        _pageCurlController.jumpToSpread(spreadIndex);
      }
      return;
    }

    if (_pageController?.hasClients == true) {
      if (mode == PageTurnMode.none) {
        _pageController!.jumpToPage(spreadIndex);
      } else {
        unawaited(
          _pageController!.animateToPage(
            spreadIndex,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    }
  }

  void _stepSpread(int delta, {required bool isDoublePage}) {
    if (_controller.pageTurnMode == PageTurnMode.curl &&
        _pageCurlController.isAttached) {
      _zoomController.value = Matrix4.identity();
      _pageCurlController.animateTurnBy(delta);
      return;
    }
    final targetPage = _controller.pageForSpreadStep(
      delta,
      isDoublePage: isDoublePage,
    );
    if (targetPage != null) {
      _jumpToPage(targetPage, isDoublePage: isDoublePage);
    }
  }

  void _toggleZoom() {
    final currentScale = _zoomController.value.getMaxScaleOnAxis();
    _zoomController.value = currentScale > 1.1
        ? Matrix4.identity()
        : Matrix4.diagonal3Values(2.0, 2.0, 1.0);
  }

  Future<void> _openToc(PdfDocument document, bool isDoublePage) async {
    if (_tocResult.entries.isEmpty && !_loadingToc) {
      await _loadTocAsync(document);
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ReaderNavigationSheet(
        bookId: widget.item.book.id,
        toc: TocBottomSheet(
          entries: _tocResult.entries,
          source: _tocResult.source,
          isLoading: _loadingToc,
          onReanalyze: () {
            Navigator.of(context).pop();
            _ensureOutlineLoaded(document, forceRefresh: true);
          },
          onSelectPage: (page) => _jumpToPage(
            page,
            isDoublePage: isDoublePage,
            jumpSource: 'toc',
          ),
        ),
        onSelectBookmarkPage: (page) => _jumpToPage(
          page,
          isDoublePage: isDoublePage,
          jumpSource: 'bookmark',
        ),
        onSelectAnnotationPage: (page) => _jumpToPage(
          page,
          isDoublePage: isDoublePage,
          jumpSource: 'annotation',
        ),
        onSearch: (query) => ref
            .read(hybridSearchEngineProvider)
            .search(query, bookId: widget.item.book.id),
        onSelectSearchPage: (page) => _jumpToPage(
          page,
          isDoublePage: isDoublePage,
          jumpSource: 'search',
        ),
        searchNotice: ReaderNavigationSheet.searchNoticeFor(
          widget.item.book.indexingStatus,
        ),
      ),
    );
  }

  void _openWordLookupSheet({
    required String term,
    String? excerpt,
    required int pageNumber,
    required bool isDoublePage,
  }) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => WordLookupSheet(
          bookId: widget.item.book.id,
          bookTitle: widget.item.book.title,
          currentPage: pageNumber,
          selectedTerm: term,
          contextExcerpt: excerpt,
          onJumpToPage: (targetPage) => _jumpToPage(
            targetPage,
            isDoublePage: isDoublePage,
            jumpSource: 'curator',
          ),
        ),
      ),
    );
  }

  /// Text of [pageNumber], read from the PDF (or its OCR).
  Future<String?> _pageText(int pageNumber) async {
    final document = _document;
    if (document == null) return null;
    final index = await _lineIndexForPage(document, pageNumber);
    final text = index.lines
        .map((line) => line.fragments.map((f) => f.text).join(' '))
        .join('\n')
        .trim();
    return text.isEmpty ? null : text;
  }

  void _openCurator({String? initialQuestion}) {
    if (!mounted || _curatorOpen) return;
    final page = _controller.currentPage;
    _curatorOpen = true;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => ReaderCuratorSheet(
          bookId: widget.item.book.id,
          bookTitle: widget.item.book.title,
          author: widget.item.book.author,
          pageNumber: page,
          loadPageText: () => _pageText(page),
          initialQuestion: initialQuestion,
        ),
      ).whenComplete(() => _curatorOpen = false),
    );
  }

  Future<void> _downloadMissingPdf({required bool bypassWifiOnly}) async {
    if (_downloadingPdf) return;
    setState(() {
      _downloadingPdf = true;
      _waitingForWifi = false;
      _downloadMessage = null;
    });
    try {
      final res =
          await ref.read(cloudPdfTransferServiceProvider).downloadBookPdf(
                widget.item.book.id,
                bypassWifiOnly: bypassWifiOnly,
              );
      if (!mounted) return;
      if (res.isSuccess && res.localPdfPath != null) {
        setState(() {
          _restoredPdfPath = res.localPdfPath;
          _waitingForWifi = false;
          _downloadMessage = res.message;
        });
      } else {
        setState(() {
          _waitingForWifi =
              res.outcome == CloudPdfTransferOutcome.waitingForWifi;
          _downloadMessage = res.message;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _downloadingPdf = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pdfPath = _restoredPdfPath ?? widget.item.book.localPdfPath;

    if (pdfPath == null || !File(pdfPath).existsSync()) {
      final missingBody = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_download_outlined, size: 48),
              const SizedBox(height: 12),
              Text(
                _downloadMessage ??
                    (widget.item.book.isDownloaded
                        ? 'Arquivo PDF local não encontrado no dispositivo.'
                        : 'PDF descarregado para economizar espaço. Baixe da nuvem ou reimporte para ler.'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey('btn-reader-download-pdf'),
                onPressed: _downloadingPdf
                    ? null
                    : () =>
                        unawaited(_downloadMissingPdf(bypassWifiOnly: false)),
                icon: _downloadingPdf
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_download_outlined),
                label: const Text('Baixar PDF da nuvem'),
              ),
              if (_waitingForWifi) ...[
                const SizedBox(height: 8),
                TextButton(
                  key: const ValueKey('btn-reader-download-mobile'),
                  onPressed: _downloadingPdf
                      ? null
                      : () => unawaited(
                            _downloadMissingPdf(bypassWifiOnly: true),
                          ),
                  child: const Text('Baixar usando dados móveis'),
                ),
              ],
            ],
          ),
        ),
      );
      if (widget.embedded) return missingBody;
      return Scaffold(
        backgroundColor: AppPalettes.backgroundFor(_controller.colorProfile),
        appBar: AppBar(title: Text(widget.item.book.title)),
        body: missingBody,
      );
    }

    final layoutBody = LayoutBuilder(
      builder: (context, constraints) {
        return ValueListenableBuilder<bool?>(
          valueListenable: _controller.doublePageOverrideNotifier,
          builder: (context, overrideValue, child) {
            return ValueListenableBuilder(
              valueListenable: _controller.cropConfig,
              builder: (context, cropValue, child) {
                return ValueListenableBuilder<PageTurnMode>(
                  valueListenable: _controller.pageTurnModeNotifier,
                  builder: (context, pageTurnMode, _) {
                    final isDoublePage =
                        _controller.resolveDoublePage(constraints);

                    return PdfDocumentViewBuilder.file(
                      pdfPath,
                      builder: (context, document) {
                        if (document == null) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (document.pages.isEmpty) {
                          return const Center(
                            child: Text('Documento PDF vazio.'),
                          );
                        }

                        _controller.syncTotalPages(document.pages.length);
                        _ensureOutlineLoaded(document);
                        _syncPageController(
                          totalPages: _controller.totalPages,
                          isDoublePage: isDoublePage,
                          pageTurnMode: pageTurnMode,
                        );

                        _document = document;
                        return Stack(
                          children: [
                            PdfViewportLayer(
                              document: document,
                              bookId: widget.item.book.id,
                              annotationsDao: ref.read(annotationsDaoProvider),
                              controller: _controller,
                              zoomController: _zoomController,
                              pageController: _pageController!,
                              pageCurlController: _pageCurlController,
                              isDoublePage: isDoublePage,
                              lineIndexLoader: (pageNumber) =>
                                  _lineIndexForPage(document, pageNumber),
                              onToggleZoom: _toggleZoom,
                              onPreviousPage: () =>
                                  _stepSpread(-1, isDoublePage: isDoublePage),
                              onNextPage: () =>
                                  _stepSpread(1, isDoublePage: isDoublePage),
                              onLookupWord: (word, excerpt, page) =>
                                  _openWordLookupSheet(
                                term: word,
                                excerpt: excerpt,
                                pageNumber: page,
                                isDoublePage: isDoublePage,
                              ),
                            ),
                            ReaderChrome(
                              bookTitle: widget.item.book.title,
                              controller: _controller,
                              isDoublePage: isDoublePage,
                              ttsLoader: PdfrxTtsContentLoader(
                                document,
                                ocrRecognizer:
                                    ref.read(ocrTextRecognizerProvider),
                              ).load,
                              onJumpToPage: (page) =>
                                  _jumpToPage(page, isDoublePage: isDoublePage),
                              onStepSpread: (delta) => _stepSpread(delta,
                                  isDoublePage: isDoublePage),
                              onPopJumpBack: () {
                                final target = _controller.popJumpBack();
                                if (target != null) {
                                  _jumpToPage(target,
                                      isDoublePage: isDoublePage);
                                }
                              },
                              onOpenWordLookup: () => _openWordLookupSheet(
                                term: '',
                                pageNumber: _controller.currentPage,
                                isDoublePage: isDoublePage,
                              ),
                              onAskCurator: _openCurator,
                              onOpenToc: () =>
                                  unawaited(_openToc(document, isDoublePage)),
                              onResetZoom: () {
                                _zoomController.value = Matrix4.identity();
                              },
                              onSelectPageTurnMode: (mode) {
                                _controller.setPageTurnMode(mode);
                                unawaited(
                                  ref
                                      .read(appSettingsProvider.notifier)
                                      .setPageTurnMode(mode),
                                );
                              },
                              onShowReadingGuide: widget.embedded
                                  ? null
                                  : () {
                                      setState(() => _showReadingGuide = true);
                                      _syncSystemUi();
                                    },
                              onClose: widget.onClosePane,
                            ),
                            if (_showReadingGuide && !widget.embedded)
                              ReaderGuideOverlay(
                                onDismiss: _dismissReadingGuide,
                              ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );

    return ValueListenableBuilder<ReadingColorProfile>(
      valueListenable: _controller.colorProfileNotifier,
      child: layoutBody,
      builder: (context, profile, child) {
        final bg = AppPalettes.backgroundFor(profile);
        if (widget.embedded) {
          return ColoredBox(color: bg, child: child);
        }
        return Scaffold(backgroundColor: bg, body: child);
      },
    );
  }
}

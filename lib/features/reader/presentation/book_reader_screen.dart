import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../app/di/core_providers.dart';
import '../../../app/theme/reading_themes.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../annotations/data/pdfrx_text_line_adapter.dart';
import '../../annotations/domain/text_line_index.dart';
import '../../tts_audio/data/pdfrx_tts_content_loader.dart';
import '../application/reader_controller.dart';
import '../domain/reader_pane_state.dart';
import 'widgets/pdf_viewport_layer.dart';
import 'widgets/reader_chrome.dart';
import 'widgets/toc_bottom_sheet.dart';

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

class _BookReaderScreenState extends ConsumerState<BookReaderScreen> {
  final TransformationController _zoomController = TransformationController();
  final Map<int, Future<TextLineIndex>> _lineIndexCache = {};

  late final ReaderPaneKey _paneKey;
  late final ProviderSubscription<ReaderController> _controllerSub;
  late final ReaderController _controller;
  late final OpenReaderBooksNotifier _openBooksNotifier;
  PdfDocument? _cachedDocument;
  PageController? _pageController;
  bool? _lastIsDoublePage;

  @override
  void initState() {
    super.initState();
    _paneKey = ReaderPaneKey(
      paneId: widget.paneId,
      bookId: widget.item.book.id,
      initialPage: widget.initialPage ?? widget.item.progress?.currentPage ?? 1,
      initialTotalPages: widget.item.book.pageCount,
    );
    _controllerSub = ref.listenManual<ReaderController>(
      readerControllerProvider(_paneKey),
      (_, __) {},
    );
    _controller = _controllerSub.read();
    _openBooksNotifier = ref.read(openReaderBooksProvider.notifier);
    unawaited(
      Future<void>.microtask(
        () => _openBooksNotifier.register(widget.item.book.id),
      ),
    );
    _zoomController.addListener(_onZoomChanged);
  }

  @override
  void dispose() {
    _zoomController.removeListener(_onZoomChanged);
    _pageController?.dispose();
    _zoomController.dispose();
    final bookId = widget.item.book.id;
    unawaited(Future<void>.microtask(() => _openBooksNotifier.unregister(bookId)));
    _controllerSub.close();
    super.dispose();
  }

  void _onZoomChanged() {
    _controller.updateZoom(_zoomController.value.getMaxScaleOnAxis());
  }

  Future<TextLineIndex> _lineIndexForPage(PdfDocument document, int pageNumber) {
    if (!identical(_cachedDocument, document)) {
      _cachedDocument = document;
      _lineIndexCache.clear();
    }
    return _lineIndexCache.putIfAbsent(pageNumber, () async {
      final page = document.pages[pageNumber - 1];
      final pageText = await page.loadText();
      return PdfrxTextLineAdapter.buildIndex(pageText);
    });
  }

  void _syncPageController({
    required int totalPages,
    required bool isDoublePage,
  }) {
    final targetSpread = _controller.computeSpreadIndexForPage(
      _controller.currentPage,
      isDoublePage: isDoublePage,
    );

    if (_pageController == null) {
      _pageController = PageController(initialPage: targetSpread);
      _lastIsDoublePage = isDoublePage;
      return;
    }

    // Re-align spread index on tablet rotation or single/double layout toggle.
    if (_lastIsDoublePage != isDoublePage) {
      _lastIsDoublePage = isDoublePage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _pageController?.hasClients != true) return;
        _pageController!.jumpToPage(targetSpread);
      });
    }
  }

  void _jumpToPage(int pageNumber, {required bool isDoublePage}) {
    final spreadIndex = _controller.computeSpreadIndexForPage(
      pageNumber,
      isDoublePage: isDoublePage,
    );
    _zoomController.value = Matrix4.identity();
    _controller.setCurrentPage(pageNumber);
    if (_pageController?.hasClients == true) {
      unawaited(
        _pageController!.animateToPage(
          spreadIndex,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  void _stepSpread(int delta, {required bool isDoublePage}) {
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
    final outline = await document.loadOutline();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TocBottomSheet(
        nodes: outline,
        onSelectPage: (page) => _jumpToPage(page, isDoublePage: isDoublePage),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pdfPath = widget.item.book.localPdfPath;

    if (pdfPath == null || !File(pdfPath).existsSync()) {
      final missingBody = Center(
        child: Text(
          widget.item.book.isDownloaded
              ? 'Arquivo PDF local não encontrado no dispositivo.'
              : 'PDF descarregado para economizar espaço. Reimporte ou baixe novamente para ler.',
          textAlign: TextAlign.center,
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
          builder: (context, _, _) {
            final isDoublePage = _controller.resolveDoublePage(constraints);

            return PdfDocumentViewBuilder.file(
              pdfPath,
              builder: (context, document) {
                if (document == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (document.pages.isEmpty) {
                  return const Center(child: Text('Documento PDF vazio.'));
                }

                _controller.syncTotalPages(document.pages.length);
                _syncPageController(
                  totalPages: _controller.totalPages,
                  isDoublePage: isDoublePage,
                );

                return Stack(
                  children: [
                    PdfViewportLayer(
                      document: document,
                      bookId: widget.item.book.id,
                      annotationsDao: ref.read(annotationsDaoProvider),
                      controller: _controller,
                      zoomController: _zoomController,
                      pageController: _pageController!,
                      isDoublePage: isDoublePage,
                      lineIndexLoader: (pageNumber) =>
                          _lineIndexForPage(document, pageNumber),
                      onToggleZoom: _toggleZoom,
                    ),
                    ReaderChrome(
                      bookTitle: widget.item.book.title,
                      controller: _controller,
                      isDoublePage: isDoublePage,
                      ttsLoader: PdfrxTtsContentLoader(document).load,
                      onJumpToPage: (page) =>
                          _jumpToPage(page, isDoublePage: isDoublePage),
                      onStepSpread: (delta) =>
                          _stepSpread(delta, isDoublePage: isDoublePage),
                      onOpenToc: () =>
                          unawaited(_openToc(document, isDoublePage)),
                      onResetZoom: () {
                        _zoomController.value = Matrix4.identity();
                      },
                      onClose: widget.onClosePane,
                    ),
                  ],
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

import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:uuid/uuid.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/reading_themes.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/annotations_dao.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../../core/database/tables/tables.dart';
import '../../annotations/data/pdfrx_text_line_adapter.dart';
import '../../annotations/domain/ink_stroke.dart';
import '../../annotations/domain/text_line_index.dart';
import '../../annotations/presentation/annotation_canvas_layer.dart';
import '../../annotations/presentation/sticky_note_overlay.dart';
import '../../focus_mode/presentation/focus_session_sheet.dart';
import '../../tts_audio/data/pdfrx_tts_content_loader.dart';
import '../../tts_audio/presentation/tts_highlight_overlay.dart';
import '../../tts_audio/presentation/tts_player_panel.dart';
import '../domain/reader_color_filter.dart';
import 'widgets/toc_bottom_sheet.dart';

/// Physical-book PDF reader supporting single/double spreads, zoom, TOC, color profiles,
/// and Milestone 2 hybrid S Pen annotations & normalized sticky notes.
class BookReaderScreen extends ConsumerStatefulWidget {
  const BookReaderScreen({
    super.key,
    required this.item,
    this.initialPage,
  });

  final BookWithProgress item;
  final int? initialPage;

  @override
  ConsumerState<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends ConsumerState<BookReaderScreen> {
  static const _uuid = Uuid();

  final TransformationController _zoomController = TransformationController();
  final Stopwatch _sessionStopwatch = Stopwatch();
  final Map<int, Future<TextLineIndex>> _lineIndexCache = {};

  late final BooksDao _booksDao;
  late final AnnotationsDao _annotationsDao;
  PdfDocument? _cachedDocument;
  PageController? _pageController;
  Timer? _progressDebounce;
  ReadingColorProfile _colorProfile = ReadingColorProfile.naturalPaper;
  AnnotationToolMode _toolMode = AnnotationToolMode.navigate;
  bool _stylusOnlyMode = true;
  bool _isActivelyDrawing = false;
  String _inkColorHex = '#1E293B';
  String _highlightColorHex = '#FFE066';
  double _strokeWidth = 2.6;
  String? _newlyCreatedNoteId;

  bool _showOverlay = true;
  bool _showTtsPanel = false;
  bool _isZoomed = false;
  double _zoomScale = 1.0;
  bool? _doublePageOverride;
  bool? _lastIsDoublePage;
  int _currentPage = 1;
  int _totalPages = 1;
  int _reportedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _booksDao = ref.read(booksDaoProvider);
    _annotationsDao = ref.read(annotationsDaoProvider);
    _currentPage = (widget.initialPage ?? widget.item.progress?.currentPage ?? 1)
        .clamp(1, 999999);
    _totalPages = widget.item.book.pageCount > 0 ? widget.item.book.pageCount : 1;
    _zoomController.addListener(_onZoomChanged);
    _sessionStopwatch.start();
  }

  @override
  void dispose() {
    _progressDebounce?.cancel();
    _sessionStopwatch.stop();
    unawaited(_flushProgress(forceImmediate: true));
    _zoomController.removeListener(_onZoomChanged);
    _pageController?.dispose();
    _zoomController.dispose();
    super.dispose();
  }

  void _onZoomChanged() {
    final nextScale = _zoomController.value.getMaxScaleOnAxis();
    final zoomed = nextScale > 1.05;
    if ((zoomed != _isZoomed || (nextScale - _zoomScale).abs() > 0.1) &&
        mounted) {
      setState(() {
        _isZoomed = zoomed;
        _zoomScale = nextScale;
      });
    }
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

  bool _resolveDoublePage(BoxConstraints constraints) {
    if (_doublePageOverride != null) return _doublePageOverride!;
    return constraints.maxWidth >= 760 &&
        constraints.maxWidth > constraints.maxHeight;
  }

  void _syncPageController({
    required int totalPages,
    required bool isDoublePage,
  }) {
    final targetSpread = ReaderSpreadHelper.spreadIndexForPage(
      pageNumber: _currentPage,
      totalPages: totalPages,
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
    final clamped = pageNumber.clamp(1, _totalPages);
    final spreadIndex = ReaderSpreadHelper.spreadIndexForPage(
      pageNumber: clamped,
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
    );
    _zoomController.value = Matrix4.identity();
    setState(() => _currentPage = clamped);
    if (_pageController?.hasClients == true) {
      unawaited(
        _pageController!.animateToPage(
          spreadIndex,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    }
    _scheduleProgressSave();
  }

  void _stepSpread(int delta, {required bool isDoublePage}) {
    final spreadCount = ReaderSpreadHelper.spreadCount(
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
    );
    final currentSpread = ReaderSpreadHelper.spreadIndexForPage(
      pageNumber: _currentPage,
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
    );
    final nextSpread = (currentSpread + delta).clamp(0, spreadCount - 1);
    final nextPages = ReaderSpreadHelper.pagesForSpread(
      spreadIndex: nextSpread,
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
    );
    if (nextPages.isNotEmpty) {
      _jumpToPage(nextPages.first, isDoublePage: isDoublePage);
    }
  }

  void _scheduleProgressSave() {
    _progressDebounce?.cancel();
    _progressDebounce = Timer(const Duration(milliseconds: 600), () {
      unawaited(_flushProgress());
    });
  }

  Future<void> _flushProgress({bool forceImmediate = false}) async {
    final elapsedSeconds = _sessionStopwatch.elapsed.inSeconds;
    final deltaSeconds = elapsedSeconds - _reportedSeconds;
    if (deltaSeconds > 0) {
      _reportedSeconds = elapsedSeconds;
    }

    if (!forceImmediate && !mounted) return;
    await _booksDao.updateReadingProgress(
      bookId: widget.item.book.id,
      currentPage: _currentPage,
      additionalSeconds: deltaSeconds > 0 ? deltaSeconds : 0,
    );
  }

  void _toggleZoom() {
    final currentScale = _zoomController.value.getMaxScaleOnAxis();
    if (currentScale > 1.1) {
      _zoomController.value = Matrix4.identity();
    } else {
      _zoomController.value = Matrix4.diagonal3Values(2.0, 2.0, 1.0);
    }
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

  Future<void> _commitInkStroke(int pageNumber, InkStroke stroke) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final b = stroke.bounds;
    await _annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: _uuid.v4(),
        bookId: widget.item.book.id,
        pageNumber: pageNumber,
        kind: AnnotationKind.freehandInk.storageValue,
        colorHex: stroke.colorHex,
        strokeWidth: stroke.baseWidth,
        opacity: Value(stroke.opacity),
        geometryJson: stroke.toGeometryJson(),
        boundsMinX: b.left,
        boundsMinY: b.top,
        boundsMaxX: b.right,
        boundsMaxY: b.bottom,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> _commitMagneticHighlight(
    int pageNumber,
    MagneticHighlightGeometry highlight,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final b = highlight.bounds;
    await _annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: _uuid.v4(),
        bookId: widget.item.book.id,
        pageNumber: pageNumber,
        kind: AnnotationKind.magneticHighlight.storageValue,
        colorHex: highlight.colorHex,
        strokeWidth: 12.0,
        opacity: Value(highlight.opacity),
        geometryJson: highlight.toGeometryJson(),
        boundsMinX: b.left,
        boundsMinY: b.top,
        boundsMaxX: b.right,
        boundsMaxY: b.bottom,
        extractedText: Value(highlight.extractedText),
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> _eraseAtNormalized(
    int pageNumber,
    Offset normPoint,
    double normRadius,
  ) async {
    await _annotationsDao.softDeleteAnnotationsIntersecting(
      bookId: widget.item.book.id,
      pageNumber: pageNumber,
      minX: (normPoint.dx - normRadius).clamp(0.0, 1.0),
      minY: (normPoint.dy - normRadius).clamp(0.0, 1.0),
      maxX: (normPoint.dx + normRadius).clamp(0.0, 1.0),
      maxY: (normPoint.dy + normRadius).clamp(0.0, 1.0),
    );
  }

  Future<void> _createStickyNoteAtNormalized(
    int pageNumber,
    Offset normPoint,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _uuid.v4();
    await _annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: id,
        bookId: widget.item.book.id,
        pageNumber: pageNumber,
        relX: normPoint.dx.clamp(0.0, 1.0),
        relY: normPoint.dy.clamp(0.0, 1.0),
        colorHex: '#FFF3A8',
        content: '',
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (mounted) {
      setState(() {
        _newlyCreatedNoteId = id;
        _toolMode = AnnotationToolMode.hybridPen;
      });
    }
  }

  Future<void> _undoLastAnnotation() async {
    final currentList = await _annotationsDao
        .watchPageAnnotations(widget.item.book.id, _currentPage)
        .first;
    if (currentList.isNotEmpty) {
      await _annotationsDao.softDeleteAnnotation(currentList.last.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pdfPath = widget.item.book.localPdfPath;
    final bgColor = AppPalettes.backgroundFor(_colorProfile);
    final isDark = _colorProfile == ReadingColorProfile.night ||
        _colorProfile == ReadingColorProfile.highContrast;
    final overlayFg = isDark ? const Color(0xFFEDE6D9) : AppPalettes.inkPrimary;

    if (pdfPath == null || !File(pdfPath).existsSync()) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(title: Text(widget.item.book.title)),
        body: const Center(
          child: Text('Arquivo PDF local não encontrado no dispositivo.'),
        ),
      );
    }

    final focusState = ref.watch(focusSessionStateProvider).value;
    final isFocusActive = focusState?.isActive ?? false;

    final blockPageSwipe = _isZoomed ||
        _isActivelyDrawing ||
        (_toolMode != AnnotationToolMode.navigate && !_stylusOnlyMode);

    return Scaffold(
      backgroundColor: bgColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDoublePage = _resolveDoublePage(constraints);

          return PdfDocumentViewBuilder.file(
            pdfPath,
            builder: (context, document) {
              if (document == null) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }
              if (document.pages.isEmpty) {
                return const Center(child: Text('Documento PDF vazio.'));
              }

              _totalPages = document.pages.length;
              _syncPageController(
                totalPages: _totalPages,
                isDoublePage: isDoublePage,
              );

              final spreadCount = ReaderSpreadHelper.spreadCount(
                totalPages: _totalPages,
                isDoublePage: isDoublePage,
              );

              return Stack(
                children: [
                  GestureDetector(
                    onTap: _toolMode == AnnotationToolMode.navigate
                        ? () => setState(() => _showOverlay = !_showOverlay)
                        : null,
                    onDoubleTap: _toolMode == AnnotationToolMode.navigate
                        ? _toggleZoom
                        : null,
                    child: InteractiveViewer(
                      transformationController: _zoomController,
                      panEnabled: !blockPageSwipe,
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: PageView.builder(
                        controller: _pageController,
                        allowImplicitScrolling: false,
                        physics: blockPageSwipe
                            ? const NeverScrollableScrollPhysics()
                            : const BouncingScrollPhysics(),
                        itemCount: spreadCount,
                        onPageChanged: (spreadIndex) {
                          final pages = ReaderSpreadHelper.pagesForSpread(
                            spreadIndex: spreadIndex,
                            totalPages: _totalPages,
                            isDoublePage: isDoublePage,
                          );
                          if (pages.isNotEmpty) {
                            setState(() => _currentPage = pages.first);
                            _scheduleProgressSave();
                          }
                        },
                        itemBuilder: (context, spreadIndex) {
                          final pages = ReaderSpreadHelper.pagesForSpread(
                            spreadIndex: spreadIndex,
                            totalPages: _totalPages,
                            isDoublePage: isDoublePage,
                          );
                          return _BookSpreadCanvas(
                            document: document,
                            bookId: widget.item.book.id,
                            annotationsDao: _annotationsDao,
                            lineIndexLoader: (pageNumber) =>
                                _lineIndexForPage(document, pageNumber),
                            pageNumbers: pages,
                            colorFilter:
                                ReaderColorFilter.forProfile(_colorProfile),
                            isDoublePage: isDoublePage,
                            toolMode: _toolMode,
                            stylusOnlyMode: _stylusOnlyMode,
                            inkColorHex: _inkColorHex,
                            highlightColorHex: _highlightColorHex,
                            strokeWidth: _strokeWidth,
                            zoomScale: _zoomScale,
                            newlyCreatedNoteId: _newlyCreatedNoteId,
                            onCommitInkStroke: _commitInkStroke,
                            onCommitMagneticHighlight:
                                _commitMagneticHighlight,
                            onEraseAtNormalized: _eraseAtNormalized,
                            onCreateStickyNoteAtNormalized:
                                _createStickyNoteAtNormalized,
                            onActiveDrawingChanged: (drawing) {
                              if (drawing != _isActivelyDrawing && mounted) {
                                setState(() => _isActivelyDrawing = drawing);
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  if (_showOverlay) ...[
                    _TopReaderBar(
                      title: widget.item.book.title,
                      foregroundColor: overlayFg,
                      backgroundColor: bgColor.withValues(alpha: 0.92),
                      colorProfile: _colorProfile,
                      isDoublePage: isDoublePage,
                      isAnnotating: _toolMode != AnnotationToolMode.navigate,
                      isTtsOpen: _showTtsPanel,
                      isFocusActive: isFocusActive,
                      onToggleAnnotationBar: () {
                        setState(() {
                          final next = _toolMode == AnnotationToolMode.navigate
                              ? AnnotationToolMode.hybridPen
                              : AnnotationToolMode.navigate;
                          _toolMode = next;
                          if (next != AnnotationToolMode.navigate) {
                            _showTtsPanel = false;
                            ref.read(ttsHighlightProvider.notifier).set(null);
                          }
                        });
                      },
                      onToggleTts: () {
                        setState(() {
                          _showTtsPanel = !_showTtsPanel;
                          if (_showTtsPanel) {
                            _toolMode = AnnotationToolMode.navigate;
                          } else {
                            ref.read(ttsHighlightProvider.notifier).set(null);
                          }
                        });
                      },
                      onOpenFocus: () {
                        unawaited(
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) =>
                                FocusSessionSheet(bookId: widget.item.book.id),
                          ),
                        );
                      },
                      onSelectProfile: (profile) {
                        setState(() => _colorProfile = profile);
                      },
                      onToggleDoublePage: () {
                        setState(() => _doublePageOverride = !isDoublePage);
                      },
                      onOpenToc: () => _openToc(document, isDoublePage),
                      onResetZoom: () {
                        _zoomController.value = Matrix4.identity();
                      },
                    ),
                    _BottomReaderBar(
                      currentPage: _currentPage,
                      totalPages: _totalPages,
                      foregroundColor: overlayFg,
                      backgroundColor: bgColor.withValues(alpha: 0.92),
                      onPreviousSpread: () =>
                          _stepSpread(-1, isDoublePage: isDoublePage),
                      onNextSpread: () =>
                          _stepSpread(1, isDoublePage: isDoublePage),
                      onPageChanged: (page) =>
                          _jumpToPage(page, isDoublePage: isDoublePage),
                    ),
                  ],
                  if (_toolMode != AnnotationToolMode.navigate)
                    _AnnotationFloatingDock(
                      toolMode: _toolMode,
                      stylusOnlyMode: _stylusOnlyMode,
                      inkColorHex: _inkColorHex,
                      highlightColorHex: _highlightColorHex,
                      strokeWidth: _strokeWidth,
                      bottomOffset: _showOverlay ? 72 : 16,
                      onSelectTool: (mode) => setState(() => _toolMode = mode),
                      onToggleStylusOnly: () =>
                          setState(() => _stylusOnlyMode = !_stylusOnlyMode),
                      onSelectInkColor: (hex) =>
                          setState(() => _inkColorHex = hex),
                      onSelectHighlightColor: (hex) =>
                          setState(() => _highlightColorHex = hex),
                      onCycleStrokeWidth: () {
                        setState(() {
                          _strokeWidth = _strokeWidth < 2.2
                              ? 2.6
                              : (_strokeWidth < 3.5 ? 4.2 : 1.8);
                        });
                      },
                      onUndo: () => unawaited(_undoLastAnnotation()),
                    ),
                  if (_showTtsPanel)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: _showOverlay ? 72 : 16,
                      child: TtsPlayerPanel(
                        bookId: widget.item.book.id,
                        bookTitle: widget.item.book.title,
                        currentPage: _currentPage,
                        totalPages: _totalPages,
                        loader: PdfrxTtsContentLoader(document).load,
                        onPageChanged: (page) {
                          if (page != _currentPage) {
                            _jumpToPage(page, isDoublePage: isDoublePage);
                          }
                        },
                        onClose: () {
                          ref.read(ttsHighlightProvider.notifier).set(null);
                          setState(() => _showTtsPanel = false);
                        },
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _BookSpreadCanvas extends StatelessWidget {
  const _BookSpreadCanvas({
    required this.document,
    required this.bookId,
    required this.annotationsDao,
    required this.lineIndexLoader,
    required this.pageNumbers,
    required this.colorFilter,
    required this.isDoublePage,
    required this.toolMode,
    required this.stylusOnlyMode,
    required this.inkColorHex,
    required this.highlightColorHex,
    required this.strokeWidth,
    required this.zoomScale,
    required this.newlyCreatedNoteId,
    required this.onCommitInkStroke,
    required this.onCommitMagneticHighlight,
    required this.onEraseAtNormalized,
    required this.onCreateStickyNoteAtNormalized,
    required this.onActiveDrawingChanged,
  });

  final PdfDocument document;
  final String bookId;
  final AnnotationsDao annotationsDao;
  final Future<TextLineIndex> Function(int pageNumber) lineIndexLoader;
  final List<int> pageNumbers;
  final ColorFilter? colorFilter;
  final bool isDoublePage;
  final AnnotationToolMode toolMode;
  final bool stylusOnlyMode;
  final String inkColorHex;
  final String highlightColorHex;
  final double strokeWidth;
  final double zoomScale;
  final String? newlyCreatedNoteId;
  final Future<void> Function(int pageNumber, InkStroke stroke) onCommitInkStroke;
  final Future<void> Function(
    int pageNumber,
    MagneticHighlightGeometry highlight,
  ) onCommitMagneticHighlight;
  final Future<void> Function(int pageNumber, Offset norm, double radius)
      onEraseAtNormalized;
  final Future<void> Function(int pageNumber, Offset norm)
      onCreateStickyNoteAtNormalized;
  final ValueChanged<bool> onActiveDrawingChanged;

  Widget _buildSheet(int pageNumber, {required bool isLeftPage}) {
    return _PageSheet(
      document: document,
      bookId: bookId,
      annotationsDao: annotationsDao,
      lineIndexLoader: lineIndexLoader,
      pageNumber: pageNumber,
      isLeftPage: isLeftPage,
      maximumDpi: isDoublePage ? 240.0 : 300.0,
      toolMode: toolMode,
      stylusOnlyMode: stylusOnlyMode,
      inkColorHex: inkColorHex,
      highlightColorHex: highlightColorHex,
      strokeWidth: strokeWidth,
      zoomScale: zoomScale,
      newlyCreatedNoteId: newlyCreatedNoteId,
      onCommitInkStroke: (s) => onCommitInkStroke(pageNumber, s),
      onCommitMagneticHighlight: (h) =>
          onCommitMagneticHighlight(pageNumber, h),
      onEraseAtNormalized: (pt, r) => onEraseAtNormalized(pageNumber, pt, r),
      onCreateStickyNoteAtNormalized: (pt) =>
          onCreateStickyNoteAtNormalized(pageNumber, pt),
      onActiveDrawingChanged: onActiveDrawingChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: isDoublePage
            ? Row(
                children: [
                  Expanded(
                    child: _buildSheet(pageNumbers.first, isLeftPage: true),
                  ),
                  Container(
                    width: 10,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.14),
                          Colors.black.withValues(alpha: 0.02),
                          Colors.black.withValues(alpha: 0.14),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: pageNumbers.length > 1
                        ? _buildSheet(pageNumbers[1], isLeftPage: false)
                        : const SizedBox.shrink(),
                  ),
                ],
              )
            : _buildSheet(pageNumbers.first, isLeftPage: false),
      ),
    );

    if (colorFilter == null) return content;
    return ColorFiltered(colorFilter: colorFilter!, child: content);
  }
}

class _PageSheet extends StatelessWidget {
  const _PageSheet({
    required this.document,
    required this.bookId,
    required this.annotationsDao,
    required this.lineIndexLoader,
    required this.pageNumber,
    required this.isLeftPage,
    required this.maximumDpi,
    required this.toolMode,
    required this.stylusOnlyMode,
    required this.inkColorHex,
    required this.highlightColorHex,
    required this.strokeWidth,
    required this.zoomScale,
    required this.newlyCreatedNoteId,
    required this.onCommitInkStroke,
    required this.onCommitMagneticHighlight,
    required this.onEraseAtNormalized,
    required this.onCreateStickyNoteAtNormalized,
    required this.onActiveDrawingChanged,
  });

  final PdfDocument document;
  final String bookId;
  final AnnotationsDao annotationsDao;
  final Future<TextLineIndex> Function(int pageNumber) lineIndexLoader;
  final int pageNumber;
  final bool isLeftPage;
  final double maximumDpi;
  final AnnotationToolMode toolMode;
  final bool stylusOnlyMode;
  final String inkColorHex;
  final String highlightColorHex;
  final double strokeWidth;
  final double zoomScale;
  final String? newlyCreatedNoteId;
  final Future<void> Function(InkStroke stroke) onCommitInkStroke;
  final Future<void> Function(MagneticHighlightGeometry highlight)
      onCommitMagneticHighlight;
  final Future<void> Function(Offset norm, double radius) onEraseAtNormalized;
  final Future<void> Function(Offset norm) onCreateStickyNoteAtNormalized;
  final ValueChanged<bool> onActiveDrawingChanged;

  @override
  Widget build(BuildContext context) {
    return PdfPageView(
      document: document,
      pageNumber: pageNumber,
      maximumDpi: maximumDpi,
      decorationBuilder: (context, pageSize, page, pageImage) {
        return Align(
          child: AspectRatio(
            aspectRatio: pageSize.width / pageSize.height,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 10,
                    offset: Offset(isLeftPage ? -2 : 2, 3),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (pageImage != null) pageImage,
                  TtsHighlightOverlay(pageNumber: pageNumber),
                  FutureBuilder<TextLineIndex>(
                    future: lineIndexLoader(pageNumber),
                    builder: (context, lineSnap) {
                      return StreamBuilder<List<Annotation>>(
                        stream: annotationsDao.watchPageAnnotations(
                          bookId,
                          pageNumber,
                        ),
                        builder: (context, annSnap) {
                          return AnnotationCanvasLayer(
                            pageWidthPt: page.width,
                            pageHeightPt: page.height,
                            lineIndex: lineSnap.data,
                            toolMode: toolMode,
                            stylusOnlyMode: stylusOnlyMode,
                            inkColorHex: inkColorHex,
                            highlightColorHex: highlightColorHex,
                            strokeWidth: strokeWidth,
                            zoomScale: zoomScale,
                            committedAnnotations: annSnap.data ?? const [],
                            onCommitInkStroke: onCommitInkStroke,
                            onCommitMagneticHighlight:
                                onCommitMagneticHighlight,
                            onEraseAtNormalized: onEraseAtNormalized,
                            onCreateStickyNoteAtNormalized:
                                onCreateStickyNoteAtNormalized,
                            onActiveDrawingChanged: onActiveDrawingChanged,
                          );
                        },
                      );
                    },
                  ),
                  StreamBuilder<List<StickyNote>>(
                    stream: annotationsDao.watchPageStickyNotes(
                      bookId,
                      pageNumber,
                    ),
                    builder: (context, noteSnap) {
                      final notes = noteSnap.data ?? const [];
                      if (notes.isEmpty) return const SizedBox.shrink();
                      return StickyNoteOverlay(
                        notes: notes,
                        initiallyExpandedNoteId: newlyCreatedNoteId,
                        onUpdateContent: annotationsDao.updateStickyNoteContent,
                        onUpdatePosition:
                            annotationsDao.updateStickyNotePosition,
                        onDeleteNote: annotationsDao.softDeleteStickyNote,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AnnotationFloatingDock extends StatelessWidget {
  const _AnnotationFloatingDock({
    required this.toolMode,
    required this.stylusOnlyMode,
    required this.inkColorHex,
    required this.highlightColorHex,
    required this.strokeWidth,
    required this.bottomOffset,
    required this.onSelectTool,
    required this.onToggleStylusOnly,
    required this.onSelectInkColor,
    required this.onSelectHighlightColor,
    required this.onCycleStrokeWidth,
    required this.onUndo,
  });

  final AnnotationToolMode toolMode;
  final bool stylusOnlyMode;
  final String inkColorHex;
  final String highlightColorHex;
  final double strokeWidth;
  final double bottomOffset;
  final ValueChanged<AnnotationToolMode> onSelectTool;
  final VoidCallback onToggleStylusOnly;
  final ValueChanged<String> onSelectInkColor;
  final ValueChanged<String> onSelectHighlightColor;
  final VoidCallback onCycleStrokeWidth;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomOffset,
      child: Center(
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(24),
          color: const Color(0xFFFAF6EE).withValues(alpha: 0.96),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ToolIcon(
                  icon: Icons.edit_rounded,
                  tooltip: 'S Pen Híbrida (Texto=Marca-texto, Margem=Tinta)',
                  selected: toolMode == AnnotationToolMode.hybridPen,
                  onTap: () => onSelectTool(AnnotationToolMode.hybridPen),
                ),
                _ToolIcon(
                  icon: Icons.auto_fix_normal_rounded,
                  tooltip: 'Borracha (ou botão lateral da S Pen)',
                  selected: toolMode == AnnotationToolMode.eraser,
                  onTap: () => onSelectTool(AnnotationToolMode.eraser),
                ),
                _ToolIcon(
                  icon: Icons.sticky_note_2_outlined,
                  tooltip: 'Inserir Post-it',
                  selected: toolMode == AnnotationToolMode.stickyNote,
                  onTap: () => onSelectTool(AnnotationToolMode.stickyNote),
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: const Text(
                    'Somente S Pen',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  selected: stylusOnlyMode,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => onToggleStylusOnly(),
                ),
                const SizedBox(width: 6),
                for (final hex in const ['#1E293B', '#9B2C2C', '#1D4ED8'])
                  _ColorDot(
                    hex: hex,
                    selected: inkColorHex == hex,
                    onTap: () => onSelectInkColor(hex),
                  ),
                const SizedBox(width: 4),
                for (final hex in const ['#FFE066', '#A7F3D0', '#FBCFE8'])
                  _ColorDot(
                    hex: hex,
                    selected: highlightColorHex == hex,
                    onTap: () => onSelectHighlightColor(hex),
                  ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(38, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  onPressed: onCycleStrokeWidth,
                  child: Text(
                    '${strokeWidth.toStringAsFixed(1)}px',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppPalettes.inkPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Desfazer última anotação',
                  icon: const Icon(Icons.undo_rounded, size: 19),
                  onPressed: onUndo,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolIcon extends StatelessWidget {
  const _ToolIcon({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor:
              selected ? AppPalettes.ribbonRed.withValues(alpha: 0.16) : null,
          foregroundColor:
              selected ? AppPalettes.ribbonRed : AppPalettes.inkPrimary,
        ),
        icon: Icon(icon, size: 20),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = parseAnnotationHexColor(hex);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 20,
        height: 20,
        margin: const EdgeInsets.symmetric(horizontal: 2.5),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.black : Colors.black26,
            width: selected ? 2.2 : 1.0,
          ),
        ),
      ),
    );
  }
}

class _TopReaderBar extends StatelessWidget {
  const _TopReaderBar({
    required this.title,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.colorProfile,
    required this.isDoublePage,
    required this.isAnnotating,
    required this.isTtsOpen,
    required this.isFocusActive,
    required this.onToggleAnnotationBar,
    required this.onToggleTts,
    required this.onOpenFocus,
    required this.onSelectProfile,
    required this.onToggleDoublePage,
    required this.onOpenToc,
    required this.onResetZoom,
  });

  final String title;
  final Color foregroundColor;
  final Color backgroundColor;
  final ReadingColorProfile colorProfile;
  final bool isDoublePage;
  final bool isAnnotating;
  final bool isTtsOpen;
  final bool isFocusActive;
  final VoidCallback onToggleAnnotationBar;
  final VoidCallback onToggleTts;
  final VoidCallback onOpenFocus;
  final ValueChanged<ReadingColorProfile> onSelectProfile;
  final VoidCallback onToggleDoublePage;
  final VoidCallback onOpenToc;
  final VoidCallback onResetZoom;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Material(
        color: backgroundColor,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.arrow_back, color: foregroundColor),
                ),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: foregroundColor,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                IconButton(
                  tooltip:
                      isTtsOpen ? 'Fechar narração' : 'Ouvir em voz alta (TTS)',
                  onPressed: onToggleTts,
                  icon: Icon(
                    isTtsOpen ? Icons.headphones : Icons.headphones_outlined,
                    color:
                        isTtsOpen ? AppPalettes.ribbonRed : foregroundColor,
                  ),
                ),
                IconButton(
                  tooltip: isFocusActive
                      ? 'Modo Foco ativo'
                      : 'Modo Foco (Pomodoro)',
                  onPressed: onOpenFocus,
                  icon: Icon(
                    isFocusActive ? Icons.timer : Icons.timer_outlined,
                    color:
                        isFocusActive ? AppPalettes.ribbonRed : foregroundColor,
                  ),
                ),
                IconButton(
                  tooltip: isAnnotating
                      ? 'Fechar barra S Pen'
                      : 'Anotações S Pen & Post-its',
                  onPressed: onToggleAnnotationBar,
                  icon: Icon(
                    isAnnotating ? Icons.draw : Icons.draw_outlined,
                    color: isAnnotating
                        ? AppPalettes.ribbonRed
                        : foregroundColor,
                  ),
                ),
                IconButton(
                  tooltip: 'Sumário',
                  onPressed: onOpenToc,
                  icon: Icon(Icons.toc, color: foregroundColor),
                ),
                IconButton(
                  tooltip: isDoublePage ? 'Página única' : 'Página dupla',
                  onPressed: onToggleDoublePage,
                  icon: Icon(
                    isDoublePage ? Icons.crop_portrait : Icons.menu_book,
                    color: foregroundColor,
                  ),
                ),
                IconButton(
                  tooltip: 'Resetar zoom',
                  onPressed: onResetZoom,
                  icon: Icon(Icons.zoom_out_map, color: foregroundColor),
                ),
                PopupMenuButton<ReadingColorProfile>(
                  tooltip: 'Perfil de cor',
                  initialValue: colorProfile,
                  icon: Icon(Icons.palette_outlined, color: foregroundColor),
                  onSelected: onSelectProfile,
                  itemBuilder: (_) => [
                    for (final profile in ReadingColorProfile.values)
                      PopupMenuItem(
                        value: profile,
                        child: Text(ReaderColorFilter.labelFor(profile)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomReaderBar extends StatelessWidget {
  const _BottomReaderBar({
    required this.currentPage,
    required this.totalPages,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.onPreviousSpread,
    required this.onNextSpread,
    required this.onPageChanged,
  });

  final int currentPage;
  final int totalPages;
  final Color foregroundColor;
  final Color backgroundColor;
  final VoidCallback onPreviousSpread;
  final VoidCallback onNextSpread;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final safeCurrent = currentPage.clamp(1, safeTotal);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Material(
        color: backgroundColor,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Página anterior',
                  onPressed: safeCurrent > 1 ? onPreviousSpread : null,
                  icon: Icon(Icons.chevron_left, color: foregroundColor),
                ),
                Text(
                  'p. $safeCurrent / $safeTotal',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: foregroundColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Expanded(
                  child: Slider(
                    min: 1,
                    max: safeTotal.toDouble(),
                    value: safeCurrent.toDouble(),
                    divisions: safeTotal > 1 ? safeTotal - 1 : null,
                    activeColor: AppPalettes.ribbonRed,
                    onChanged: (value) => onPageChanged(value.round()),
                  ),
                ),
                IconButton(
                  tooltip: 'Próxima página',
                  onPressed: safeCurrent < safeTotal ? onNextSpread : null,
                  icon: Icon(Icons.chevron_right, color: foregroundColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

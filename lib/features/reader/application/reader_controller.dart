import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/reading_themes.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/annotations_dao.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../../core/database/tables/tables.dart';
import '../../annotations/domain/ink_stroke.dart';
import '../../annotations/presentation/annotation_canvas_layer.dart';
import '../domain/reader_color_filter.dart';

/// Immutable snapshot of active S Pen / sticky-note tool settings so updates
/// only rebuild the overlay layer and floating dock—never the PDF viewport.
class ReaderToolState {
  const ReaderToolState({
    this.toolMode = AnnotationToolMode.navigate,
    this.stylusOnlyMode = true,
    this.inkColorHex = '#1E293B',
    this.highlightColorHex = '#FFE066',
    this.strokeWidth = 2.6,
    this.newlyCreatedNoteId,
  });

  final AnnotationToolMode toolMode;
  final bool stylusOnlyMode;
  final String inkColorHex;
  final String highlightColorHex;
  final double strokeWidth;
  final String? newlyCreatedNoteId;

  ReaderToolState copyWith({
    AnnotationToolMode? toolMode,
    bool? stylusOnlyMode,
    String? inkColorHex,
    String? highlightColorHex,
    double? strokeWidth,
    String? newlyCreatedNoteId,
    bool clearNewlyCreatedNoteId = false,
  }) {
    return ReaderToolState(
      toolMode: toolMode ?? this.toolMode,
      stylusOnlyMode: stylusOnlyMode ?? this.stylusOnlyMode,
      inkColorHex: inkColorHex ?? this.inkColorHex,
      highlightColorHex: highlightColorHex ?? this.highlightColorHex,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      newlyCreatedNoteId: clearNewlyCreatedNoteId
          ? null
          : (newlyCreatedNoteId ?? this.newlyCreatedNoteId),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReaderToolState &&
        other.toolMode == toolMode &&
        other.stylusOnlyMode == stylusOnlyMode &&
        other.inkColorHex == inkColorHex &&
        other.highlightColorHex == highlightColorHex &&
        other.strokeWidth == strokeWidth &&
        other.newlyCreatedNoteId == newlyCreatedNoteId;
  }

  @override
  int get hashCode => Object.hash(
        toolMode,
        stylusOnlyMode,
        inkColorHex,
        highlightColorHex,
        strokeWidth,
        newlyCreatedNoteId,
      );
}

/// Coordinates reader pagination, reading-time tracking, zoom/swipe locking,
/// and S Pen annotation persistence without coupling to PDFium widgets.
///
/// High-frequency state (active S Pen drawing, zoom scale, tool colors/widths)
/// lives in dedicated [ValueNotifier]s so ink strokes and tool changes never
/// trigger rebuilds on the underlying PDF viewport.
class ReaderController extends ChangeNotifier {
  ReaderController({
    required this.bookId,
    required int initialPage,
    required int initialTotalPages,
    required BooksDao booksDao,
    required AnnotationsDao annotationsDao,
    Uuid? uuid,
    Duration progressDebounceDuration = const Duration(milliseconds: 600),
  })  : _booksDao = booksDao,
        _annotationsDao = annotationsDao,
        _uuid = uuid ?? const Uuid(),
        _progressDebounceDuration = progressDebounceDuration,
        _totalPages = initialTotalPages > 0 ? initialTotalPages : 1,
        _currentPage = initialPage.clamp(
          1,
          initialTotalPages > 0 ? initialTotalPages : 1,
        ) {
    _sessionStopwatch.start();
  }

  final String bookId;
  final BooksDao _booksDao;
  final AnnotationsDao _annotationsDao;
  final Uuid _uuid;
  final Duration _progressDebounceDuration;

  final Stopwatch _sessionStopwatch = Stopwatch();
  Timer? _progressDebounce;
  int _reportedSeconds = 0;
  bool _disposed = false;

  /// Isolated notifiers for performance-critical S Pen & viewport interactions.
  final ValueNotifier<bool> isActivelyDrawing = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isZoomed = ValueNotifier<bool>(false);
  final ValueNotifier<double> zoomScale = ValueNotifier<double>(1.0);
  final ValueNotifier<ReaderToolState> toolState =
      ValueNotifier<ReaderToolState>(const ReaderToolState());
  final ValueNotifier<bool> blockPageSwipe = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isNavigateMode = ValueNotifier<bool>(true);
  final ValueNotifier<ReadingColorProfile> colorProfileNotifier =
      ValueNotifier<ReadingColorProfile>(ReadingColorProfile.naturalPaper);
  final ValueNotifier<bool?> doublePageOverrideNotifier =
      ValueNotifier<bool?>(null);

  int _currentPage;
  int _totalPages;
  bool _showOverlay = true;
  bool _showTtsPanel = false;

  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  ReadingColorProfile get colorProfile => colorProfileNotifier.value;
  bool get showOverlay => _showOverlay;
  bool get showTtsPanel => _showTtsPanel;
  bool? get doublePageOverride => doublePageOverrideNotifier.value;
  bool get isAnnotating => toolState.value.toolMode != AnnotationToolMode.navigate;

  /// Synchronizes document page count once the PDF metadata is loaded.
  void syncTotalPages(int total) {
    final normalized = total > 0 ? total : 1;
    _totalPages = normalized;
    if (_currentPage > normalized) {
      _currentPage = normalized;
    } else if (_currentPage < 1) {
      _currentPage = 1;
    }
  }

  bool resolveDoublePage(BoxConstraints constraints) {
    final override = doublePageOverrideNotifier.value;
    if (override != null) return override;
    return constraints.maxWidth >= 760 &&
        constraints.maxWidth > constraints.maxHeight;
  }

  void setCurrentPage(int pageNumber, {bool scheduleSave = true}) {
    final clamped = pageNumber.clamp(1, _totalPages);
    if (clamped != _currentPage) {
      _currentPage = clamped;
      if (!_disposed) notifyListeners();
    }
    if (scheduleSave) {
      scheduleProgressSave();
    }
  }

  int computeSpreadIndexForPage(int pageNumber, {required bool isDoublePage}) {
    final clamped = pageNumber.clamp(1, _totalPages);
    return ReaderSpreadHelper.spreadIndexForPage(
      pageNumber: clamped,
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
    );
  }

  int? pageForSpreadStep(int delta, {required bool isDoublePage}) {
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
    return nextPages.isEmpty ? null : nextPages.first;
  }

  void updateZoom(double nextScale) {
    final zoomed = nextScale > 1.05;
    if (zoomed != isZoomed.value) {
      isZoomed.value = zoomed;
      _syncSwipeLock();
    }
    if ((nextScale - zoomScale.value).abs() > 0.1) {
      zoomScale.value = nextScale;
    }
  }

  void toggleOverlay() {
    _showOverlay = !_showOverlay;
    if (!_disposed) notifyListeners();
  }

  void setColorProfile(ReadingColorProfile profile) {
    if (colorProfileNotifier.value == profile) return;
    colorProfileNotifier.value = profile;
    if (!_disposed) notifyListeners();
  }

  void toggleDoublePage(bool currentIsDoublePage) {
    doublePageOverrideNotifier.value = !currentIsDoublePage;
    if (!_disposed) notifyListeners();
  }

  /// Toggles annotation mode. Returns `true` if an open TTS panel was closed
  /// so callers can clear any active TTS sentence highlight.
  bool toggleAnnotationBar() {
    final current = toolState.value;
    final nextMode = current.toolMode == AnnotationToolMode.navigate
        ? AnnotationToolMode.hybridPen
        : AnnotationToolMode.navigate;

    toolState.value = current.copyWith(toolMode: nextMode);
    _syncSwipeLock();

    var closedTts = false;
    if (nextMode != AnnotationToolMode.navigate && _showTtsPanel) {
      _showTtsPanel = false;
      closedTts = true;
      if (!_disposed) notifyListeners();
    }
    return closedTts;
  }

  void toggleTtsPanel() {
    _showTtsPanel = !_showTtsPanel;
    if (_showTtsPanel &&
        toolState.value.toolMode != AnnotationToolMode.navigate) {
      toolState.value =
          toolState.value.copyWith(toolMode: AnnotationToolMode.navigate);
      _syncSwipeLock();
    }
    if (!_disposed) notifyListeners();
  }

  void closeTtsPanel() {
    if (!_showTtsPanel) return;
    _showTtsPanel = false;
    if (!_disposed) notifyListeners();
  }

  void selectTool(AnnotationToolMode mode) {
    if (toolState.value.toolMode == mode) return;
    toolState.value = toolState.value.copyWith(toolMode: mode);
    _syncSwipeLock();
  }

  void toggleStylusOnly() {
    toolState.value = toolState.value.copyWith(
      stylusOnlyMode: !toolState.value.stylusOnlyMode,
    );
    _syncSwipeLock();
  }

  void selectInkColor(String hex) {
    if (toolState.value.inkColorHex == hex) return;
    toolState.value = toolState.value.copyWith(inkColorHex: hex);
  }

  void selectHighlightColor(String hex) {
    if (toolState.value.highlightColorHex == hex) return;
    toolState.value = toolState.value.copyWith(highlightColorHex: hex);
  }

  void cycleStrokeWidth() {
    final current = toolState.value.strokeWidth;
    final next = current < 2.2 ? 2.6 : (current < 3.5 ? 4.2 : 1.8);
    toolState.value = toolState.value.copyWith(strokeWidth: next);
  }

  void setActiveDrawing(bool drawing) {
    if (drawing == isActivelyDrawing.value) return;
    isActivelyDrawing.value = drawing;
    _syncSwipeLock();
  }

  void _syncSwipeLock() {
    final currentTools = toolState.value;
    final navigate = currentTools.toolMode == AnnotationToolMode.navigate;
    if (navigate != isNavigateMode.value) {
      isNavigateMode.value = navigate;
    }
    final shouldBlock = isZoomed.value ||
        isActivelyDrawing.value ||
        (!navigate && !currentTools.stylusOnlyMode);
    if (shouldBlock != blockPageSwipe.value) {
      blockPageSwipe.value = shouldBlock;
    }
  }

  void scheduleProgressSave() {
    _progressDebounce?.cancel();
    _progressDebounce = Timer(_progressDebounceDuration, () {
      unawaited(flushProgress());
    });
  }

  Future<void> flushProgress({bool forceImmediate = false}) async {
    final elapsedSeconds = _sessionStopwatch.elapsed.inSeconds;
    final deltaSeconds = elapsedSeconds - _reportedSeconds;
    if (deltaSeconds > 0) {
      _reportedSeconds = elapsedSeconds;
    }

    if (!forceImmediate && _disposed) return;
    try {
      await _booksDao.updateReadingProgress(
        bookId: bookId,
        currentPage: _currentPage,
        additionalSeconds: deltaSeconds > 0 ? deltaSeconds : 0,
      );
    } catch (_) {
      // Ignore late flushes if the database was already closed during teardown
      // (e.g. Drift wraps StateError in CouldNotRollBackException).
      if (!_disposed) rethrow;
    }
  }

  Future<void> commitInkStroke(int pageNumber, InkStroke stroke) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final b = stroke.bounds;
    await _annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: _uuid.v4(),
        bookId: bookId,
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

  Future<void> commitMagneticHighlight(
    int pageNumber,
    MagneticHighlightGeometry highlight,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final b = highlight.bounds;
    await _annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: _uuid.v4(),
        bookId: bookId,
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

  Future<void> eraseAtNormalized(
    int pageNumber,
    Offset normPoint,
    double normRadius,
  ) async {
    await _annotationsDao.softDeleteAnnotationsIntersecting(
      bookId: bookId,
      pageNumber: pageNumber,
      minX: (normPoint.dx - normRadius).clamp(0.0, 1.0),
      minY: (normPoint.dy - normRadius).clamp(0.0, 1.0),
      maxX: (normPoint.dx + normRadius).clamp(0.0, 1.0),
      maxY: (normPoint.dy + normRadius).clamp(0.0, 1.0),
    );
  }

  Future<void> createStickyNoteAtNormalized(
    int pageNumber,
    Offset normPoint,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _uuid.v4();
    await _annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: id,
        bookId: bookId,
        pageNumber: pageNumber,
        relX: normPoint.dx.clamp(0.0, 1.0),
        relY: normPoint.dy.clamp(0.0, 1.0),
        colorHex: '#FFF3A8',
        content: '',
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (!_disposed) {
      toolState.value = toolState.value.copyWith(
        newlyCreatedNoteId: id,
        toolMode: AnnotationToolMode.hybridPen,
      );
      _syncSwipeLock();
    }
  }

  Future<void> undoLastAnnotation() async {
    final currentList =
        await _annotationsDao.watchPageAnnotations(bookId, _currentPage).first;
    if (currentList.isNotEmpty) {
      await _annotationsDao.softDeleteAnnotation(currentList.last.id);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _progressDebounce?.cancel();
    _sessionStopwatch.stop();
    unawaited(flushProgress(forceImmediate: true));
    isActivelyDrawing.dispose();
    isZoomed.dispose();
    zoomScale.dispose();
    toolState.dispose();
    blockPageSwipe.dispose();
    isNavigateMode.dispose();
    colorProfileNotifier.dispose();
    doublePageOverrideNotifier.dispose();
    super.dispose();
  }
}

import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/reading_themes.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/annotations_dao.dart';
import '../../../core/database/daos/bookmarks_dao.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../../core/database/tables/tables.dart';
import '../../annotations/domain/ink_stroke.dart';
import '../domain/chapter_progress_calculator.dart';
import '../domain/navigation_jump_history.dart';
import '../domain/page_turn_mode.dart';
import '../domain/pdf_page_crop_calculator.dart';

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
/// crop/split framing, jump history, chapter progress, edge brightness, and
/// S Pen / TTS quick-annotation persistence without coupling to PDFium widgets.
class ReaderController extends ChangeNotifier {
  ReaderController({
    required this.bookId,
    required int initialPage,
    required int initialTotalPages,
    required BooksDao booksDao,
    required AnnotationsDao annotationsDao,
    required BookmarksDao bookmarksDao,
    String? initialTtsLanguage,
    this.initialTtsPage,
    this.initialTtsSegmentIndex,
    bool initialStylusOnlyMode = true,
    bool initialShowOverlay = false,
    PageTurnMode initialPageTurnMode = PageTurnMode.curl,
    ValueChanged<double>? onPersistBrightness,
    Duration brightnessDebounceDuration = const Duration(milliseconds: 500),
    Uuid? uuid,
    Duration progressDebounceDuration = const Duration(milliseconds: 600),
  })  : _booksDao = booksDao,
        _annotationsDao = annotationsDao,
        _bookmarksDao = bookmarksDao,
        _onPersistBrightness = onPersistBrightness,
        _brightnessDebounceDuration = brightnessDebounceDuration,
        _uuid = uuid ?? const Uuid(),
        _progressDebounceDuration = progressDebounceDuration,
        _showOverlay = initialShowOverlay,
        _totalPages = initialTotalPages > 0 ? initialTotalPages : 1,
        _currentPage = initialPage.clamp(
          1,
          initialTotalPages > 0 ? initialTotalPages : 1,
        ),
        toolState = ValueNotifier<ReaderToolState>(
          ReaderToolState(stylusOnlyMode: initialStylusOnlyMode),
        ),
        preferredTtsLanguage = ValueNotifier<String?>(initialTtsLanguage),
        pageTurnModeNotifier = ValueNotifier<PageTurnMode>(initialPageTurnMode) {
    _sessionStopwatch.start();
  }

  final String bookId;
  final BooksDao _booksDao;
  final AnnotationsDao _annotationsDao;
  final BookmarksDao _bookmarksDao;
  final ValueChanged<double>? _onPersistBrightness;
  final Duration _brightnessDebounceDuration;
  final Uuid _uuid;
  final Duration _progressDebounceDuration;
  final int? initialTtsPage;
  final int? initialTtsSegmentIndex;

  final Stopwatch _sessionStopwatch = Stopwatch();
  final NavigationJumpHistory _jumpHistory = NavigationJumpHistory();
  Timer? _progressDebounce;
  Timer? _brightnessDebounce;
  int _reportedSeconds = 0;
  bool _disposed = false;
  bool _togglingBookmark = false;

  /// Isolated notifiers for performance-critical S Pen & viewport interactions.
  final ValueNotifier<bool> isActivelyDrawing = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isZoomed = ValueNotifier<bool>(false);
  final ValueNotifier<double> zoomScale = ValueNotifier<double>(1.0);
  final ValueNotifier<ReaderToolState> toolState;
  final ValueNotifier<bool> blockPageSwipe = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isNavigateMode = ValueNotifier<bool>(true);
  final ValueNotifier<ReadingColorProfile> colorProfileNotifier =
      ValueNotifier<ReadingColorProfile>(ReadingColorProfile.naturalPaper);
  final ValueNotifier<bool?> doublePageOverrideNotifier =
      ValueNotifier<bool?>(null);

  /// Nível 8 comfort, navigation, and TTS lock notifiers.
  final ValueNotifier<CropConfig> cropConfig =
      ValueNotifier<CropConfig>(const CropConfig());
  final ValueNotifier<double> brightnessLevel = ValueNotifier<double>(1.0);
  final ValueNotifier<NavigationJumpEntry?> backJumpTarget =
      ValueNotifier<NavigationJumpEntry?>(null);
  final ValueNotifier<List<ChapterOutlineEntry>> outlineEntries =
      ValueNotifier<List<ChapterOutlineEntry>>(const []);
  final ValueNotifier<String?> preferredTtsLanguage;
  final ValueNotifier<PageTurnMode> pageTurnModeNotifier;

  int _currentPage;
  int _totalPages;
  bool _showOverlay;
  bool _showTtsPanel = false;

  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  ReadingColorProfile get colorProfile => colorProfileNotifier.value;
  PageTurnMode get pageTurnMode => pageTurnModeNotifier.value;
  bool get showOverlay => _showOverlay;
  bool get showTtsPanel => _showTtsPanel;
  bool? get doublePageOverride => doublePageOverrideNotifier.value;
  bool get isAnnotating => toolState.value.toolMode != AnnotationToolMode.navigate;

  ChapterProgress? get currentChapterProgress =>
      ChapterProgressCalculator.forPage(
        currentPage: _currentPage,
        totalPages: _totalPages,
        outline: outlineEntries.value,
      );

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

  /// Automatically adapts single-page (portrait) ↔ double-page (landscape tablet),
  /// forcing single-column mode when double-scanned page splitting is active.
  bool resolveDoublePage(BoxConstraints constraints) {
    if (cropConfig.value.splitDoubleScannedPages) return false;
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

  void recordJump({
    required int fromPage,
    required int toPage,
    required String source,
  }) {
    _jumpHistory.recordJump(fromPage: fromPage, toPage: toPage, source: source);
    backJumpTarget.value = _jumpHistory.peek;
  }

  int? popJumpBack() {
    final entry = _jumpHistory.popBack();
    backJumpTarget.value = _jumpHistory.peek;
    return entry?.pageNumber;
  }

  void setOutline(List<ChapterOutlineEntry> entries) {
    outlineEntries.value = List<ChapterOutlineEntry>.unmodifiable(entries);
    if (!_disposed) notifyListeners();
  }

  void toggleAutoCropMargins() {
    final current = cropConfig.value;
    cropConfig.value =
        current.copyWith(autoCropMargins: !current.autoCropMargins);
  }

  void setCropPaddingRatio(double ratio) {
    cropConfig.value = cropConfig.value.copyWith(paddingRatio: ratio);
  }

  void toggleSplitDoubleScannedPages() {
    final current = cropConfig.value;
    cropConfig.value = current.copyWith(
      splitDoubleScannedPages: !current.splitDoubleScannedPages,
    );
    if (!_disposed) notifyListeners();
  }

  void setBrightness(double value) {
    final clamped = value.clamp(0.2, 1.0);
    if ((clamped - brightnessLevel.value).abs() < 0.005) return;
    brightnessLevel.value = clamped;
    _brightnessDebounce?.cancel();
    if (_onPersistBrightness != null) {
      _brightnessDebounce = Timer(_brightnessDebounceDuration, () {
        if (!_disposed) {
          _onPersistBrightness(brightnessLevel.value);
        }
      });
    }
  }

  Future<void> setPreferredTtsLanguage(String? language) async {
    final clean = (language == null || language.trim().isEmpty)
        ? null
        : language.trim();
    preferredTtsLanguage.value = clean;
    await _booksDao.updateBookOrganization(
      bookId: bookId,
      preferredTtsLanguage: clean,
      clearPreferredTtsLanguage: clean == null,
    );
  }

  int computeSpreadIndexForPage(int pageNumber, {required bool isDoublePage}) {
    return PdfPageCropCalculator.spreadIndexForPage(
      pageNumber: pageNumber,
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
      splitDoubleScannedPages: cropConfig.value.splitDoubleScannedPages,
    );
  }

  int? pageForSpreadStep(int delta, {required bool isDoublePage}) {
    final split = cropConfig.value.splitDoubleScannedPages;
    final spreadCount = PdfPageCropCalculator.spreadCount(
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
      splitDoubleScannedPages: split,
    );
    if (spreadCount <= 0) return null;
    final currentSpread = PdfPageCropCalculator.spreadIndexForPage(
      pageNumber: _currentPage,
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
      splitDoubleScannedPages: split,
    );
    final nextSpread = (currentSpread + delta).clamp(0, spreadCount - 1);
    final slots = PdfPageCropCalculator.slotsForSpread(
      spreadIndex: nextSpread,
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
      splitDoubleScannedPages: split,
    );
    return slots.isEmpty ? null : slots.first.pageNumber;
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

  void setOverlayVisible(bool visible) {
    if (_showOverlay == visible) return;
    _showOverlay = visible;
    if (!_disposed) notifyListeners();
  }

  void setColorProfile(ReadingColorProfile profile) {
    if (colorProfileNotifier.value == profile) return;
    colorProfileNotifier.value = profile;
    if (!_disposed) notifyListeners();
  }

  void setPageTurnMode(PageTurnMode mode) {
    if (pageTurnModeNotifier.value == mode) return;
    pageTurnModeNotifier.value = mode;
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

  /// Counts reading time only while the app is on screen.
  void setAppVisible(bool visible) {
    if (_disposed) return;
    if (visible) {
      if (!_sessionStopwatch.isRunning) _sessionStopwatch.start();
    } else if (_sessionStopwatch.isRunning) {
      _sessionStopwatch.stop();
      unawaited(flushProgress());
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
      // Ignore late flushes if the database was already closed during teardown.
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

  /// Creates a persistent magnetic highlight directly from an active TTS passage.
  Future<void> commitTtsSegmentHighlight(
    int pageNumber,
    List<Rect> rects,
    String extractedText,
  ) async {
    if (rects.isEmpty) return;
    await commitMagneticHighlight(
      pageNumber,
      MagneticHighlightGeometry(
        normalizedRects: rects,
        colorHex: toolState.value.highlightColorHex,
        extractedText: extractedText.trim().isEmpty ? null : extractedText.trim(),
      ),
    );
  }

  /// Creates a sticky note anchored beside the currently narrated TTS passage.
  Future<void> createStickyNoteForTtsSegment(
    int pageNumber,
    List<Rect> rects,
    String excerpt,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _uuid.v4();
    final anchor = rects.isNotEmpty
        ? Offset(
            (rects.first.right + 0.02).clamp(0.05, 0.92),
            rects.first.top.clamp(0.05, 0.92),
          )
        : const Offset(0.84, 0.14);

    await _annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: id,
        bookId: bookId,
        pageNumber: pageNumber,
        relX: anchor.dx,
        relY: anchor.dy,
        colorHex: '#FFF3A8',
        content: excerpt.trim(),
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (!_disposed) {
      toolState.value = toolState.value.copyWith(newlyCreatedNoteId: id);
    }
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

  /// Page numbers on screen: one page, or both pages of an open spread.
  List<int> visiblePages({required bool isDoublePage}) {
    return PdfPageCropCalculator.slotsForSpread(
      spreadIndex: computeSpreadIndexForPage(
        _currentPage,
        isDoublePage: isDoublePage,
      ),
      totalPages: _totalPages,
      isDoublePage: isDoublePage,
      splitDoubleScannedPages: cropConfig.value.splitDoubleScannedPages,
    ).map((slot) => slot.pageNumber).toList(growable: false);
  }

  /// Bookmarks the current page, or removes the bookmarks already on screen.
  /// Returns the removed bookmarks so callers can offer to restore them.
  Future<List<Bookmark>> toggleBookmark({required bool isDoublePage}) async {
    if (_togglingBookmark) return const [];
    _togglingBookmark = true;
    try {
      final page = _currentPage;
      final label = currentChapterProgress?.chapterTitle ?? 'Página $page';
      final visible = visiblePages(isDoublePage: isDoublePage);
      final existing = (await _bookmarksDao.getBookBookmarks(bookId))
          .where((b) => visible.contains(b.pageNumber))
          .toList(growable: false);

      if (existing.isNotEmpty) {
        for (final bookmark in existing) {
          await _bookmarksDao.softDeleteBookmark(bookmark.id);
        }
        return existing;
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      await _bookmarksDao.upsertBookmark(
        BookmarksCompanion.insert(
          id: _uuid.v4(),
          bookId: bookId,
          pageNumber: page,
          label: label,
          createdAt: now,
          updatedAt: now,
        ),
      );
      return const [];
    } finally {
      _togglingBookmark = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _progressDebounce?.cancel();
    _brightnessDebounce?.cancel();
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
    cropConfig.dispose();
    brightnessLevel.dispose();
    backJumpTarget.dispose();
    outlineEntries.dispose();
    preferredTtsLanguage.dispose();
    pageTurnModeNotifier.dispose();
    super.dispose();
  }
}

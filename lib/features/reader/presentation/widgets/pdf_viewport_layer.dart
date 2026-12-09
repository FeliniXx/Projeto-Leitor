import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/daos/annotations_dao.dart';
import '../../../annotations/domain/text_line_index.dart';
import '../../application/reader_controller.dart';
import '../../domain/pdf_page_crop_calculator.dart';
import '../../domain/reader_color_filter.dart';
import 'edge_brightness_gesture.dart';
import 'pdf_cropped_page_frame.dart';
import 'reader_overlays_stack.dart';

typedef WordLookupCallback = void Function(
  String word,
  String? lineExcerpt,
  int pageNumber,
);

/// Zoomable PDF spread viewport (`PageView` + `InteractiveViewer`) decoupled from
/// chrome bars and active S Pen overlay repaints. Supports automatic margin
/// cropping, double-scanned page splitting, edge brightness control, and
/// long-press word lookup.
class PdfViewportLayer extends StatelessWidget {
  const PdfViewportLayer({
    super.key,
    required this.document,
    required this.bookId,
    required this.annotationsDao,
    required this.controller,
    required this.zoomController,
    required this.pageController,
    required this.isDoublePage,
    required this.lineIndexLoader,
    required this.onToggleZoom,
    this.onPreviousPage,
    this.onNextPage,
    this.onLookupWord,
  });

  final PdfDocument document;
  final String bookId;
  final AnnotationsDao annotationsDao;
  final ReaderController controller;
  final TransformationController zoomController;
  final PageController pageController;
  final bool isDoublePage;
  final Future<TextLineIndex> Function(int pageNumber) lineIndexLoader;
  final VoidCallback onToggleZoom;
  final VoidCallback? onPreviousPage;
  final VoidCallback? onNextPage;
  final WordLookupCallback? onLookupWord;

  @override
  Widget build(BuildContext context) {
    final totalPages = controller.totalPages;

    final viewport = ValueListenableBuilder<CropConfig>(
      valueListenable: controller.cropConfig,
      builder: (context, crop, _) {
        final split = crop.splitDoubleScannedPages;
        final spreadCount = PdfPageCropCalculator.spreadCount(
          totalPages: totalPages,
          isDoublePage: isDoublePage,
          splitDoubleScannedPages: split,
        );

        final interactiveViewport = ValueListenableBuilder<bool>(
          valueListenable: controller.blockPageSwipe,
          builder: (context, blockSwipe, _) {
            return InteractiveViewer(
              transformationController: zoomController,
              panEnabled: !blockSwipe,
              minScale: 1.0,
              maxScale: 4.0,
              child: PageView.builder(
                controller: pageController,
                allowImplicitScrolling: false,
                physics: blockSwipe
                    ? const NeverScrollableScrollPhysics()
                    : const BouncingScrollPhysics(),
                itemCount: spreadCount,
                onPageChanged: (spreadIndex) {
                  final slots = PdfPageCropCalculator.slotsForSpread(
                    spreadIndex: spreadIndex,
                    totalPages: totalPages,
                    isDoublePage: isDoublePage,
                    splitDoubleScannedPages: split,
                  );
                  if (slots.isNotEmpty) {
                    controller.setCurrentPage(slots.first.pageNumber);
                  }
                },
                itemBuilder: (context, spreadIndex) {
                  final slots = PdfPageCropCalculator.slotsForSpread(
                    spreadIndex: spreadIndex,
                    totalPages: totalPages,
                    isDoublePage: isDoublePage,
                    splitDoubleScannedPages: split,
                  );
                  return _BookSpreadCanvas(
                    document: document,
                    bookId: bookId,
                    annotationsDao: annotationsDao,
                    controller: controller,
                    lineIndexLoader: lineIndexLoader,
                    slots: slots,
                    isDoublePage: isDoublePage && !split,
                    cropConfig: crop,
                    onLookupWord: onLookupWord,
                  );
                },
              ),
            );
          },
        );

        return ValueListenableBuilder<bool>(
          valueListenable: controller.isNavigateMode,
          child: interactiveViewport,
          builder: (context, canTapNavigate, child) {
            return LayoutBuilder(
              builder: (context, boxConstraints) {
                return GestureDetector(
                  onTapUp: !canTapNavigate
                      ? null
                      : (details) {
                          final width = boxConstraints.maxWidth;
                          final ratio = width > 0
                              ? details.localPosition.dx / width
                              : 0.5;
                          if (ratio < 0.28) {
                            (onPreviousPage ?? controller.toggleOverlay)();
                          } else if (ratio > 0.72) {
                            (onNextPage ?? controller.toggleOverlay)();
                          } else {
                            controller.toggleOverlay();
                          }
                        },
                  onDoubleTap: canTapNavigate ? onToggleZoom : null,
                  child: child,
                );
              },
            );
          },
        );
      },
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        viewport,
        ValueListenableBuilder<double>(
          valueListenable: controller.brightnessLevel,
          builder: (context, brightness, _) {
            final darkness = ((1.0 - brightness) * 0.72).clamp(0.0, 0.65);
            return Stack(
              fit: StackFit.expand,
              children: [
                if (darkness > 0.005)
                  IgnorePointer(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: darkness),
                    ),
                  ),
                EdgeBrightnessGesture(
                  brightness: brightness,
                  onBrightnessChanged: controller.setBrightness,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _BookSpreadCanvas extends StatelessWidget {
  const _BookSpreadCanvas({
    required this.document,
    required this.bookId,
    required this.annotationsDao,
    required this.controller,
    required this.lineIndexLoader,
    required this.slots,
    required this.isDoublePage,
    required this.cropConfig,
    this.onLookupWord,
  });

  final PdfDocument document;
  final String bookId;
  final AnnotationsDao annotationsDao;
  final ReaderController controller;
  final Future<TextLineIndex> Function(int pageNumber) lineIndexLoader;
  final List<PdfVirtualPageSlot> slots;
  final bool isDoublePage;
  final CropConfig cropConfig;
  final WordLookupCallback? onLookupWord;

  Widget _buildSheet(PdfVirtualPageSlot slot, {required bool isLeftPage}) {
    return _PageSheet(
      document: document,
      bookId: bookId,
      annotationsDao: annotationsDao,
      controller: controller,
      lineIndexLoader: lineIndexLoader,
      slot: slot,
      isLeftPage: isLeftPage,
      maximumDpi: isDoublePage ? 240.0 : 300.0,
      cropConfig: cropConfig,
      onLookupWord: onLookupWord,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) return const SizedBox.shrink();

    final content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: isDoublePage
            ? Row(
                children: [
                  Expanded(
                    child: _buildSheet(slots.first, isLeftPage: true),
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
                    child: slots.length > 1
                        ? _buildSheet(slots[1], isLeftPage: false)
                        : const SizedBox.shrink(),
                  ),
                ],
              )
            : _buildSheet(slots.first, isLeftPage: false),
      ),
    );

    return ValueListenableBuilder<ReadingColorProfile>(
      valueListenable: controller.colorProfileNotifier,
      child: content,
      builder: (context, profile, child) {
        final filter = ReaderColorFilter.forProfile(profile);
        if (filter == null) return child!;
        return ColorFiltered(colorFilter: filter, child: child);
      },
    );
  }
}

class _PageSheet extends StatelessWidget {
  const _PageSheet({
    required this.document,
    required this.bookId,
    required this.annotationsDao,
    required this.controller,
    required this.lineIndexLoader,
    required this.slot,
    required this.isLeftPage,
    required this.maximumDpi,
    required this.cropConfig,
    this.onLookupWord,
  });

  final PdfDocument document;
  final String bookId;
  final AnnotationsDao annotationsDao;
  final ReaderController controller;
  final Future<TextLineIndex> Function(int pageNumber) lineIndexLoader;
  final PdfVirtualPageSlot slot;
  final bool isLeftPage;
  final double maximumDpi;
  final CropConfig cropConfig;
  final WordLookupCallback? onLookupWord;

  void _handleLongPress(
    LongPressStartDetails details,
    Size pageBoxSize,
    double pageWidthPt,
    double pageHeightPt,
    TextLineIndex? lineIndex,
  ) {
    if (onLookupWord == null ||
        !controller.isNavigateMode.value ||
        lineIndex == null ||
        pageBoxSize.width <= 0 ||
        pageBoxSize.height <= 0) {
      return;
    }
    final normX = (details.localPosition.dx / pageBoxSize.width).clamp(0.0, 1.0);
    final normY =
        (details.localPosition.dy / pageBoxSize.height).clamp(0.0, 1.0);
    final pdfPt = TextPoint(
      normX * pageWidthPt,
      (1.0 - normY) * pageHeightPt,
    );
    final hits = lineIndex.hitTest(pdfPt, tolerance: 8.0);
    if (hits.isEmpty) return;
    final hit = hits.first;
    final word = hit.matchedFragments.isNotEmpty
        ? hit.matchedFragments.first.text.trim()
        : hit.text.split(RegExp(r'\s+')).first;
    if (word.isEmpty) return;
    onLookupWord!(word, hit.text, slot.pageNumber);
  }

  @override
  Widget build(BuildContext context) {
    final lineIndexFuture = lineIndexLoader(slot.pageNumber);

    return PdfPageView(
      document: document,
      pageNumber: slot.pageNumber,
      maximumDpi: maximumDpi,
      decorationBuilder: (context, pageSize, page, pageImage) {
        return FutureBuilder<TextLineIndex>(
          future: lineIndexFuture,
          builder: (context, lineSnap) {
            final lineIndex = lineSnap.data;
            final visibleRect = PdfPageCropCalculator.computeVisibleRect(
              half: slot.half,
              autoCropMargins: cropConfig.autoCropMargins,
              lineIndex: lineIndex,
              pageWidthPt: page.width,
              pageHeightPt: page.height,
              paddingRatio: cropConfig.paddingRatio,
            );

            return Align(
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
                child: PdfCroppedPageFrame(
                  fullAspectRatio: pageSize.width / pageSize.height,
                  visibleRect: visibleRect,
                  child: LayoutBuilder(
                    builder: (context, fullBoxConstraints) {
                      final boxSize = Size(
                        fullBoxConstraints.maxWidth,
                        fullBoxConstraints.maxHeight,
                      );
                      return GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onLongPressStart: onLookupWord == null
                            ? null
                            : (details) => _handleLongPress(
                                  details,
                                  boxSize,
                                  page.width,
                                  page.height,
                                  lineIndex,
                                ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (pageImage != null)
                              RepaintBoundary(child: pageImage),
                            ReaderOverlaysStack(
                              bookId: bookId,
                              pageNumber: slot.pageNumber,
                              pageWidthPt: page.width,
                              pageHeightPt: page.height,
                              annotationsDao: annotationsDao,
                              lineIndexFuture: lineIndexFuture,
                              controller: controller,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

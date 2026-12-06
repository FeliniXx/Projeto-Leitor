import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/daos/annotations_dao.dart';
import '../../../annotations/domain/text_line_index.dart';
import '../../application/reader_controller.dart';
import '../../domain/reader_color_filter.dart';
import 'reader_overlays_stack.dart';

/// Zoomable PDF spread viewport (`PageView` + `InteractiveViewer`) decoupled from
/// chrome bars and active S Pen overlay repaints.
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

  @override
  Widget build(BuildContext context) {
    final totalPages = controller.totalPages;
    final spreadCount = ReaderSpreadHelper.spreadCount(
      totalPages: totalPages,
      isDoublePage: isDoublePage,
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
              final pages = ReaderSpreadHelper.pagesForSpread(
                spreadIndex: spreadIndex,
                totalPages: totalPages,
                isDoublePage: isDoublePage,
              );
              if (pages.isNotEmpty) {
                controller.setCurrentPage(pages.first);
              }
            },
            itemBuilder: (context, spreadIndex) {
              final pages = ReaderSpreadHelper.pagesForSpread(
                spreadIndex: spreadIndex,
                totalPages: totalPages,
                isDoublePage: isDoublePage,
              );
              return _BookSpreadCanvas(
                document: document,
                bookId: bookId,
                annotationsDao: annotationsDao,
                controller: controller,
                lineIndexLoader: lineIndexLoader,
                pageNumbers: pages,
                isDoublePage: isDoublePage,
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
        return GestureDetector(
          onTap: canTapNavigate ? controller.toggleOverlay : null,
          onDoubleTap: canTapNavigate ? onToggleZoom : null,
          child: child,
        );
      },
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
    required this.pageNumbers,
    required this.isDoublePage,
  });

  final PdfDocument document;
  final String bookId;
  final AnnotationsDao annotationsDao;
  final ReaderController controller;
  final Future<TextLineIndex> Function(int pageNumber) lineIndexLoader;
  final List<int> pageNumbers;
  final bool isDoublePage;

  Widget _buildSheet(int pageNumber, {required bool isLeftPage}) {
    return _PageSheet(
      document: document,
      bookId: bookId,
      annotationsDao: annotationsDao,
      controller: controller,
      lineIndexLoader: lineIndexLoader,
      pageNumber: pageNumber,
      isLeftPage: isLeftPage,
      maximumDpi: isDoublePage ? 240.0 : 300.0,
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
    required this.pageNumber,
    required this.isLeftPage,
    required this.maximumDpi,
  });

  final PdfDocument document;
  final String bookId;
  final AnnotationsDao annotationsDao;
  final ReaderController controller;
  final Future<TextLineIndex> Function(int pageNumber) lineIndexLoader;
  final int pageNumber;
  final bool isLeftPage;
  final double maximumDpi;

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
                  if (pageImage != null) RepaintBoundary(child: pageImage),
                  ReaderOverlaysStack(
                    bookId: bookId,
                    pageNumber: pageNumber,
                    pageWidthPt: page.width,
                    pageHeightPt: page.height,
                    annotationsDao: annotationsDao,
                    lineIndexFuture: lineIndexLoader(pageNumber),
                    controller: controller,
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

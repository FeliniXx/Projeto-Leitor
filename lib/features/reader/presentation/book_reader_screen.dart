import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/reading_themes.dart';
import '../../../core/database/daos/books_dao.dart';
import '../domain/reader_color_filter.dart';
import 'widgets/toc_bottom_sheet.dart';

/// Physical-book PDF reader supporting single/double spreads, zoom, TOC, and color profiles.
class BookReaderScreen extends ConsumerStatefulWidget {
  const BookReaderScreen({
    super.key,
    required this.item,
  });

  final BookWithProgress item;

  @override
  ConsumerState<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends ConsumerState<BookReaderScreen> {
  final TransformationController _zoomController = TransformationController();
  final Stopwatch _sessionStopwatch = Stopwatch();

  late final BooksDao _booksDao;
  PageController? _pageController;
  Timer? _progressDebounce;
  ReadingColorProfile _colorProfile = ReadingColorProfile.naturalPaper;
  bool _showOverlay = true;
  bool _isZoomed = false;
  bool? _doublePageOverride;
  bool? _lastIsDoublePage;
  int _currentPage = 1;
  int _totalPages = 1;
  int _reportedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _booksDao = ref.read(booksDaoProvider);
    _currentPage = (widget.item.progress?.currentPage ?? 1).clamp(1, 999999);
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
    final zoomed = _zoomController.value.getMaxScaleOnAxis() > 1.05;
    if (zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoomed);
    }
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
      _pageController!.animateToPage(
        spreadIndex,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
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
                    onTap: () => setState(() => _showOverlay = !_showOverlay),
                    onDoubleTap: _toggleZoom,
                    child: InteractiveViewer(
                      transformationController: _zoomController,
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: PageView.builder(
                        controller: _pageController,
                        allowImplicitScrolling: false,
                        physics: _isZoomed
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
                            pageNumbers: pages,
                            colorFilter:
                                ReaderColorFilter.forProfile(_colorProfile),
                            isDoublePage: isDoublePage,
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
    required this.pageNumbers,
    required this.colorFilter,
    required this.isDoublePage,
  });

  final PdfDocument document;
  final List<int> pageNumbers;
  final ColorFilter? colorFilter;
  final bool isDoublePage;

  @override
  Widget build(BuildContext context) {
    final maximumDpi = isDoublePage ? 240.0 : 300.0;

    final content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: isDoublePage
            ? Row(
                children: [
                  Expanded(
                    child: _PageSheet(
                      document: document,
                      pageNumber: pageNumbers.first,
                      isLeftPage: true,
                      maximumDpi: maximumDpi,
                    ),
                  ),
                  // Subtle central book gutter crease shadow.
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
                        ? _PageSheet(
                            document: document,
                            pageNumber: pageNumbers[1],
                            isLeftPage: false,
                            maximumDpi: maximumDpi,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              )
            : _PageSheet(
                document: document,
                pageNumber: pageNumbers.first,
                isLeftPage: false,
                maximumDpi: maximumDpi,
              ),
      ),
    );

    if (colorFilter == null) return content;
    return ColorFiltered(colorFilter: colorFilter!, child: content);
  }
}

class _PageSheet extends StatelessWidget {
  const _PageSheet({
    required this.document,
    required this.pageNumber,
    required this.isLeftPage,
    required this.maximumDpi,
  });

  final PdfDocument document;
  final int pageNumber;
  final bool isLeftPage;
  final double maximumDpi;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: PdfPageView(
        document: document,
        pageNumber: pageNumber,
        maximumDpi: maximumDpi,
        decoration: const BoxDecoration(color: Colors.white),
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

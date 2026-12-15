import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/daos/books_dao.dart';
import '../../../../core/database/tables/tables.dart';
import '../../domain/bookshelf_metrics.dart';
import 'red_ribbon_bookmark.dart';
import 'wood_shelf_surface.dart';

/// Interactive shelf block supporting two physical states:
/// - Collapsed: books stacked side-by-side showing their spines + subtle bookmark tab.
/// - Expanded: fluid transition revealing front covers, progress bars, and draped red ribbon.
///
/// Tapping the collapsed spines opens [_FocusedShelfZoomDialog] with the whole
/// shelf enlarged; the header button still toggles the inline expansion.
class BookBlockCard extends StatefulWidget {
  const BookBlockCard({
    super.key,
    required this.group,
    required this.onBookTap,
    this.onBookActions,
    this.onRenameShelf,
    this.initiallyExpanded = false,
  });

  final BookshelfGroup group;
  final ValueChanged<BookWithProgress> onBookTap;
  final ValueChanged<BookWithProgress>? onBookActions;
  final VoidCallback? onRenameShelf;
  final bool initiallyExpanded;

  @override
  State<BookBlockCard> createState() => _BookBlockCardState();
}

class _BookBlockCardState extends State<BookBlockCard> {
  static const int _maxPrecachedPerBlock = 12;
  static const int _coverCacheWidthPx = 480;

  late bool _isExpanded = widget.initiallyExpanded;
  final Set<String> _precachedPaths = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheBlockCovers();
  }

  @override
  void didUpdateWidget(covariant BookBlockCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group.books != widget.group.books) {
      _precacheBlockCovers();
    }
  }

  void _precacheBlockCovers() {
    var count = 0;
    for (final item in widget.group.books) {
      if (count >= _maxPrecachedPerBlock) break;
      final path = item.book.coverImagePath;
      if (path == null || path.isEmpty || _precachedPaths.contains(path)) {
        continue;
      }
      _precachedPaths.add(path);
      count++;
      final provider = ResizeImage.resizeIfNeeded(
        _coverCacheWidthPx,
        null,
        FileImage(File(path)),
      );
      unawaited(
        precacheImage(
          provider,
          context,
          onError: (_, __) {
            _precachedPaths.remove(path);
          },
        ),
      );
    }
  }

  void _toggleExpanded() {
    setState(() => _isExpanded = !_isExpanded);
  }

  void _openShelfZoom() {
    final onBookTap = widget.onBookTap;
    final onBookActions = widget.onBookActions;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    unawaited(
      showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Fechar estante ampliada',
        barrierColor: Colors.black54,
        transitionDuration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 260),
        pageBuilder: (dialogContext, _, __) {
          // The dialog holds a snapshot of the shelf, so it closes before
          // handing over to flows that may edit, remove, or open a book.
          void closeThen(
            ValueChanged<BookWithProgress> action,
            BookWithProgress item,
          ) {
            Navigator.of(dialogContext).pop();
            action(item);
          }

          return _FocusedShelfZoomDialog(
            group: widget.group,
            onBookTap: (item) => closeThen(onBookTap, item),
            onBookActions: onBookActions == null
                ? null
                : (item) => closeThen(onBookActions, item),
          );
        },
        transitionBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.86, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = widget.group.shelf;
    final books = widget.group.books;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: InkWell(
                        onTap: widget.onRenameShelf,
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            shelf.name,
                            semanticsLabel: widget.onRenameShelf == null
                                ? null
                                : '${shelf.name}, renomear prateleira',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppPalettes.inkPrimary,
                                ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppPalettes.warmWoodSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppPalettes.shelfLedge.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        '${books.length}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: _toggleExpanded,
                icon: Icon(
                  _isExpanded ? Icons.unfold_less : Icons.unfold_more,
                  size: 18,
                ),
                label: Text(_isExpanded ? 'Recolher' : 'Expandir'),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  alignment: Alignment.bottomCenter,
                  scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
                  child: child,
                ),
              );
            },
            child: _isExpanded
                ? RepaintBoundary(
                    key: const ValueKey('expanded'),
                    child: _ExpandedCoverShelf(
                      books: books,
                      coverCacheWidthPx: _coverCacheWidthPx,
                      onBookTap: widget.onBookTap,
                      onBookActions: widget.onBookActions,
                    ),
                  )
                : RepaintBoundary(
                    key: const ValueKey('collapsed'),
                    child: _CollapsedSpineStack(
                      books: books,
                      shelfName: shelf.name,
                      onTap: _openShelfZoom,
                    ),
                  ),
          ),
        ),
        const ShelfPlank(),
      ],
    );
  }
}

class _CollapsedSpineStack extends StatelessWidget {
  const _CollapsedSpineStack({
    required this.books,
    required this.shelfName,
    required this.onTap,
  });

  final List<BookWithProgress> books;
  final String shelfName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ampliar estante $shelfName',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < books.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _BookSpineItem(
                      item: books[i],
                      index: i,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookSpineItem extends StatelessWidget {
  const _BookSpineItem({
    required this.item,
    required this.index,
  });

  final BookWithProgress item;
  final int index;

  @override
  Widget build(BuildContext context) {
    final spineColor = BookshelfMetrics.parseHexColor(item.book.spineColorHex);
    final textColor = BookshelfMetrics.contrastingInkFor(spineColor);
    final width = BookshelfMetrics.spineThicknessForPages(item.book.pageCount);
    final height =
        BookshelfMetrics.spineHeightForBook(index, item.book.pageCount);
    final isActive = item.status == ReadingStatus.inProgress;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color.lerp(spineColor, Colors.white, 0.14)!,
                spineColor,
                Color.lerp(spineColor, Colors.black, 0.24)!,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 4,
                offset: const Offset(2, 1),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
          child: Column(
            children: [
              Container(
                height: 1.5,
                color: textColor.withValues(alpha: 0.35),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Center(
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Text(
                      item.book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: 1.5,
                color: textColor.withValues(alpha: 0.35),
              ),
            ],
          ),
        ),
        if (isActive)
          const Positioned(
            top: -5,
            child: RedRibbonBookmark(isSpineView: true),
          ),
      ],
    );
  }
}

class _ExpandedCoverShelf extends StatelessWidget {
  const _ExpandedCoverShelf({
    required this.books,
    required this.coverCacheWidthPx,
    required this.onBookTap,
    this.onBookActions,
  });

  final List<BookWithProgress> books;
  final int coverCacheWidthPx;
  final ValueChanged<BookWithProgress> onBookTap;
  final ValueChanged<BookWithProgress>? onBookActions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Wrap(
        spacing: 14,
        runSpacing: 16,
        children: [
          for (final item in books)
            _BookFrontCoverTile(
              item: item,
              coverCacheWidthPx: coverCacheWidthPx,
              onTap: () => onBookTap(item),
              onActions: onBookActions == null ? null : () => onBookActions!(item),
            ),
        ],
      ),
    );
  }
}

/// Enlarged view of a single shelf, with bigger covers in a scrollable grid.
///
/// Rows are built lazily so shelves with hundreds of books stay cheap to open.
class _FocusedShelfZoomDialog extends StatelessWidget {
  const _FocusedShelfZoomDialog({
    required this.group,
    required this.onBookTap,
    this.onBookActions,
  });

  static const double _maxTileWidth = 200;
  static const double _tileGap = 16;

  /// Matches the stored cover width, keeping enlarged covers sharp.
  static const int _coverCacheWidthPx = 640;

  final BookshelfGroup group;
  final ValueChanged<BookWithProgress> onBookTap;
  final ValueChanged<BookWithProgress>? onBookActions;

  @override
  Widget build(BuildContext context) {
    final books = group.books;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Dialog(
        key: const ValueKey('shelf-zoom-dialog'),
        insetPadding: const EdgeInsets.all(12),
        backgroundColor: AppPalettes.warmWoodLight,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        group.shelf.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppPalettes.inkPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      books.length == 1 ? '1 livro' : '${books.length} livros',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppPalettes.inkPrimary.withValues(alpha: 0.65),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('shelf-zoom-close'),
                      tooltip: 'Fechar',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth - 32;
                    final columns =
                        ((width + _tileGap) / (_maxTileWidth + _tileGap))
                            .ceil()
                            .clamp(1, 12);
                    final tileWidth =
                        (width - _tileGap * (columns - 1)) / columns;
                    final rowCount = (books.length / columns).ceil();

                    return ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: rowCount,
                      separatorBuilder: (_, __) => const SizedBox(height: 20),
                      itemBuilder: (_, row) => _buildRow(
                        books.skip(row * columns).take(columns).toList(),
                        tileWidth,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(List<BookWithProgress> rowBooks, double tileWidth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < rowBooks.length; i++) ...[
              if (i > 0) const SizedBox(width: _tileGap),
              _BookFrontCoverTile(
                item: rowBooks[i],
                coverWidth: tileWidth,
                coverCacheWidthPx: _coverCacheWidthPx,
                onTap: () => onBookTap(rowBooks[i]),
                onActions: onBookActions == null
                    ? null
                    : () => onBookActions!(rowBooks[i]),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        const ShelfPlank(),
      ],
    );
  }
}

class _BookFrontCoverTile extends StatelessWidget {
  const _BookFrontCoverTile({
    required this.item,
    required this.coverCacheWidthPx,
    required this.onTap,
    this.onActions,
    this.coverWidth = 118,
  });

  final BookWithProgress item;
  final double coverWidth;
  final int coverCacheWidthPx;
  final VoidCallback onTap;
  final VoidCallback? onActions;

  double get _coverHeight => coverWidth * 168 / 118;

  @override
  Widget build(BuildContext context) {
    final isActive = item.status == ReadingStatus.inProgress;
    final ratio = item.completionRatio;
    final percentLabel = item.status == ReadingStatus.completed
        ? 'Concluído'
        : item.status == ReadingStatus.inProgress
            ? '${(ratio * 100).round()}% • p.${item.progress?.currentPage ?? 1}'
            : 'Não lido';

    return InkWell(
      onTap: onTap,
      onLongPress: onActions,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: coverWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: coverWidth,
              height: _coverHeight,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: coverWidth,
                        maxHeight: _coverHeight,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 8,
                              offset: const Offset(2, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: _buildCoverImage(),
                        ),
                      ),
                    ),
                    if (item.book.isFavorite || !item.book.isDownloaded)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.58),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (item.book.isFavorite)
                                const Icon(
                                  Icons.star_rounded,
                                  size: 13,
                                  color: Colors.amber,
                                ),
                              if (!item.book.isDownloaded) ...[
                                if (item.book.isFavorite)
                                  const SizedBox(width: 2),
                                const Icon(
                                  Icons.cloud_outlined,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (isActive)
                      const Positioned(
                        top: -4,
                        right: 12,
                        child: RedRibbonBookmark(isSpineView: false),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Subtle progress bar under each volume.
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: item.status == ReadingStatus.completed ? 1.0 : ratio,
                minHeight: 4,
                backgroundColor:
                    AppPalettes.shelfLedge.withValues(alpha: 0.35),
                valueColor: AlwaysStoppedAnimation<Color>(
                  item.status == ReadingStatus.completed
                      ? const Color(0xFF3E6B48)
                      : AppPalettes.ribbonRed,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppPalettes.inkPrimary,
                        ),
                  ),
                ),
                if (onActions != null)
                  IconButton(
                    key: ValueKey('book-actions-${item.book.id}'),
                    tooltip: 'Opções do livro',
                    onPressed: onActions,
                    icon: const Icon(Icons.more_vert, size: 16),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              percentLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppPalettes.inkPrimary.withValues(alpha: 0.65),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverImage() {
    final path = item.book.coverImagePath;
    if (path != null && path.isNotEmpty) {
      return Image(
        image: ResizeImage.resizeIfNeeded(
          coverCacheWidthPx,
          null,
          FileImage(File(path)),
        ),
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => SizedBox(
          width: coverWidth,
          height: _coverHeight,
          child: _FallbackBookCover(item: item),
        ),
      );
    }
    return SizedBox(
      width: coverWidth,
      height: _coverHeight,
      child: _FallbackBookCover(item: item),
    );
  }
}

class _FallbackBookCover extends StatelessWidget {
  const _FallbackBookCover({required this.item});

  final BookWithProgress item;

  @override
  Widget build(BuildContext context) {
    final color = BookshelfMetrics.parseHexColor(item.book.spineColorHex);
    final textColor = BookshelfMetrics.contrastingInkFor(color);

    // The favorite/cloud badge sits on the top-left corner of the cover.
    final hasBadge = item.book.isFavorite || !item.book.isDownloaded;

    return Container(
      padding: EdgeInsets.fromLTRB(10, hasBadge ? 28 : 10, 10, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.12)!,
            color,
            Color.lerp(color, Colors.black, 0.18)!,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              item.book.title,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (item.book.author != null)
            Text(
              item.book.author!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor.withValues(alpha: 0.8),
                fontSize: 10,
              ),
            ),
        ],
      ),
    );
  }
}

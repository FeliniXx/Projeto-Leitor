import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../core/database/daos/books_dao.dart';
import '../../domain/bookshelf_metrics.dart';

/// Front cover of a book: its cover image, or [BookCoverFallback] without one.
class BookCoverArt extends StatelessWidget {
  const BookCoverArt({
    super.key,
    required this.item,
    required this.cacheWidthPx,
    this.fit = BoxFit.cover,
  });

  final BookWithProgress item;
  final int cacheWidthPx;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final path = item.book.coverImagePath;
    if (path == null || path.isEmpty) return BookCoverFallback(item: item);
    return Image(
      image:
          ResizeImage.resizeIfNeeded(cacheWidthPx, null, FileImage(File(path))),
      fit: fit,
      errorBuilder: (context, error, stack) => BookCoverFallback(item: item),
    );
  }
}

/// Cover drawn from the book's spine color when it has no cover image.
class BookCoverFallback extends StatelessWidget {
  const BookCoverFallback({super.key, required this.item});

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

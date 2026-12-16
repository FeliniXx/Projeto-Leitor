import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/database/daos/books_dao.dart';
import '../../domain/bookshelf_metrics.dart';
import 'book_cover_art.dart';

/// A book standing on a shelf that turns from its spine to its front cover.
///
/// Spine and cover are two faces hinged on their shared edge: the spine swings
/// back to the left as the cover comes forward. The direction is part of the
/// geometry, so every book turns the same way, and turns back the same way.
class RevealingBook extends StatelessWidget {
  const RevealingBook({
    super.key,
    required this.item,
    required this.height,
    required this.revealed,
    required this.onTap,
    this.onLongPress,
  });

  final BookWithProgress item;
  final double height;
  final bool revealed;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  static const Duration turnDuration = Duration(milliseconds: 480);

  /// Width over height of a front cover.
  static const double coverAspect = 0.68;

  double get spineWidth =>
      BookshelfMetrics.spineThicknessForPages(item.book.pageCount) *
      height /
      170;

  double get coverWidth => height * coverAspect;

  @override
  Widget build(BuildContext context) {
    final cacheWidth =
        (coverWidth * MediaQuery.devicePixelRatioOf(context)).round();
    return TweenAnimationBuilder<double>(
      tween: Tween(end: revealed ? 1.0 : 0.0),
      duration: turnDuration,
      curve: Curves.easeInOutCubic,
      builder: (context, turn, _) {
        final angle = turn * math.pi / 2;
        final spineShown = spineWidth * math.cos(angle);
        final coverShown = coverWidth * math.sin(angle);
        return Semantics(
          button: true,
          label: item.book.title,
          child: GestureDetector(
            key: ValueKey('revealing-book-${item.book.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            onLongPress: onLongPress,
            child: SizedBox(
              width: spineShown + coverShown,
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (spineShown > 0.5)
                    Positioned(
                      left: spineShown - spineWidth,
                      top: 0,
                      width: spineWidth,
                      height: height,
                      child: Transform(
                        alignment: Alignment.centerRight,
                        transform: _perspective()..rotateY(angle),
                        child: _shaded(_SpineFace(item: item), turn * 0.45),
                      ),
                    ),
                  if (coverShown > 0.5)
                    Positioned(
                      left: spineShown,
                      top: 0,
                      width: coverWidth,
                      height: height,
                      child: Transform(
                        alignment: Alignment.centerLeft,
                        transform: _perspective()..rotateY(angle - math.pi / 2),
                        child: _shaded(
                          ClipRRect(
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(3),
                            ),
                            child: BookCoverArt(
                              item: item,
                              cacheWidthPx: cacheWidth,
                            ),
                          ),
                          (1 - turn) * 0.45,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Matrix4 _perspective() => Matrix4.identity()..setEntry(3, 2, 0.0012);

  /// Darkens a face as it turns away from the light.
  static Widget _shaded(Widget child, double amount) {
    if (amount <= 0.01) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        ColoredBox(color: Colors.black.withValues(alpha: amount)),
      ],
    );
  }
}

class _SpineFace extends StatelessWidget {
  const _SpineFace({required this.item});

  final BookWithProgress item;

  @override
  Widget build(BuildContext context) {
    final color = BookshelfMetrics.parseHexColor(item.book.spineColorHex);
    final ink = BookshelfMetrics.contrastingInkFor(color);
    final band = Container(height: 1.5, color: ink.withValues(alpha: 0.35));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(3)),
        gradient: LinearGradient(
          colors: [
            Color.lerp(color, Colors.white, 0.14)!,
            color,
            Color.lerp(color, Colors.black, 0.24)!,
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
        child: Column(
          children: [
            band,
            Expanded(
              child: Center(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Text(
                    item.book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            band,
          ],
        ),
      ),
    );
  }
}

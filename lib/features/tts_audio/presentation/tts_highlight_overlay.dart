import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';

/// Paints the passage currently being narrated over the PDF page [pageNumber].
/// Coordinates are normalized to the page box, so it stays aligned at any zoom.
class TtsHighlightOverlay extends ConsumerWidget {
  const TtsHighlightOverlay({
    super.key,
    required this.pageNumber,
    this.bookId,
  });

  final int pageNumber;
  final String? bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highlight = ref.watch(ttsHighlightProvider);
    if (highlight == null ||
        (bookId != null &&
            highlight.bookId != null &&
            highlight.bookId != bookId) ||
        highlight.pageNumber != pageNumber ||
        highlight.rects.isEmpty) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _HighlightPainter(highlight.rects),
        ),
      ),
    );
  }
}

class _HighlightPainter extends CustomPainter {
  const _HighlightPainter(this.rects);

  final List<Rect> rects;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = const Color(0xFFFFC107).withValues(alpha: 0.38);
    final edge = Paint()
      ..color = const Color(0xFFFF8F00).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final r in rects) {
      final px = Rect.fromLTRB(
        r.left * size.width,
        r.top * size.height,
        r.right * size.width,
        r.bottom * size.height,
      ).inflate(1.5);
      final rr = RRect.fromRectAndRadius(px, const Radius.circular(3));
      canvas.drawRRect(rr, fill);
      canvas.drawRRect(rr, edge);
    }
  }

  @override
  bool shouldRepaint(covariant _HighlightPainter old) => old.rects != rects;
}

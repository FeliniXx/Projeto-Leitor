import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/reading_themes.dart';

/// Visual representation of the continuous red bookmark:
/// - [isSpineView] = true: subtle red tab peeking from the top of the spine.
/// - [isSpineView] = false: full ribbon draped over the front cover.
class RedRibbonBookmark extends StatelessWidget {
  const RedRibbonBookmark({
    super.key,
    required this.isSpineView,
  });

  final bool isSpineView;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: isSpineView ? const Size(12, 18) : const Size(18, 46),
      painter: _RedRibbonPainter(isSpineView: isSpineView),
    );
  }
}

class _RedRibbonPainter extends CustomPainter {
  const _RedRibbonPainter({required this.isSpineView});

  final bool isSpineView;

  @override
  void paint(Canvas canvas, Size size) {
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);

    final ribbonPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFD6382E),
          AppPalettes.ribbonRed,
          Color(0xFF8E1B14),
        ],
      ).createShader(Offset.zero & size);

    final path = Path();
    if (isSpineView) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width * 0.5, size.height - 4)
        ..lineTo(0, size.height)
        ..close();
    } else {
      // Top fold crease + ribbon draping down over the cover with V-notch tail.
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width * 0.5, size.height - 8)
        ..lineTo(0, size.height)
        ..close();
    }

    canvas.save();
    canvas.translate(1.2, 1.8);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    canvas.drawPath(path, ribbonPaint);

    // Subtle top fold highlight to convey continuity over the top edge.
    final foldHighlight = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1.5;
    canvas.drawLine(const Offset(0, 1.5), Offset(size.width, 1.5), foldHighlight);
  }

  @override
  bool shouldRepaint(covariant _RedRibbonPainter oldDelegate) {
    return oldDelegate.isSpineView != isSpineView;
  }
}

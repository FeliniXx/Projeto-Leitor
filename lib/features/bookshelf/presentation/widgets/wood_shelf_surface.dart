import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/reading_themes.dart';

/// Renders a subtle warm wood / parchment backdrop for the virtual bookshelf.
class WoodShelfBackground extends StatelessWidget {
  const WoodShelfBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _WoodGrainPainter(),
      child: child,
    );
  }
}

class _WoodGrainPainter extends CustomPainter {
  const _WoodGrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = AppPalettes.warmWoodLight;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final grainPaint = Paint()
      ..color = AppPalettes.shelfLedge.withValues(alpha: 0.10)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const spacing = 22.0;
    for (double y = 12; y < size.height; y += spacing) {
      final path = Path()..moveTo(0, y);
      final wave = (y % 44 == 12) ? 3.5 : -2.5;
      path.quadraticBezierTo(size.width * 0.5, y + wave, size.width, y);
      canvas.drawPath(path, grainPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Physical shelf plank drawn underneath each book stack.
class ShelfPlank extends StatelessWidget {
  const ShelfPlank({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 14,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFD6BE9F),
            Color(0xFFB5926E),
            Color(0xFF8E6B4B),
          ],
        ),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
    );
  }
}

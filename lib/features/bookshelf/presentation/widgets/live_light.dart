import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A small living light: a glow that breathes and flickers, and, for a
/// candle, the flame itself swaying above the wick. The light sits at the
/// centre of the box, with the wick there when [flame] is set.
///
/// Stays still when the platform asks for reduced motion.
class LiveLight extends StatefulWidget {
  const LiveLight({super.key, this.flame = false, this.seed = 0});

  /// Draw a candle flame rising from the centre.
  final bool flame;

  /// Keeps lights side by side out of step.
  final double seed;

  @override
  State<LiveLight> createState() => _LiveLightState();
}

class _LiveLightState extends State<LiveLight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _LightPainter(
            clock: _clock,
            flame: widget.flame,
            seed: widget.seed,
          ),
        ),
      ),
    );
  }
}

class _LightPainter extends CustomPainter {
  _LightPainter({required this.clock, required this.flame, required this.seed})
      : super(repaint: clock);

  final Animation<double> clock;
  final bool flame;
  final double seed;

  /// Uneven flicker made of out-of-step waves; around 1.
  double _flicker(double t) {
    const p = 2 * math.pi;
    return 1 +
        0.07 * math.sin(p * (5 * t + seed)) +
        0.05 * math.sin(p * (11 * t + seed * 1.7)) +
        0.03 * math.sin(p * (23 * t + seed * 2.3));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final f = _flicker(t);
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // Warm light thrown around, brighter at the source.
    final glowCentre = flame ? c.translate(0, -r * 0.35) : c;
    canvas.drawCircle(
      glowCentre,
      r * f,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = ui.Gradient.radial(
          glowCentre,
          r * f,
          [
            Color.fromRGBO(255, 214, 140, 0.55 * f.clamp(0, 1.2)),
            const Color.fromRGBO(255, 170, 80, 0.18),
            const Color.fromRGBO(255, 150, 60, 0),
          ],
          const [0, 0.35, 1],
        ),
    );
    if (!flame) return;
    // The flame: a teardrop over the wick whose tip sways and stretches.
    final h = r * 0.42 * (0.94 + 0.12 * (f - 1) / 0.15);
    final w = r * 0.13;
    final sway = r *
        0.05 *
        (math.sin(2 * math.pi * (3 * t + seed)) +
            0.5 * math.sin(2 * math.pi * (8 * t + seed)));
    final base = c;
    final tip = base.translate(sway, -h);
    Path drop(double scale) => Path()
      ..moveTo(base.dx, base.dy + w * 0.5 * scale)
      ..cubicTo(
        base.dx - w * scale,
        base.dy,
        tip.dx - w * 0.6 * scale,
        base.dy - h * 0.5 * scale,
        base.dx + (tip.dx - base.dx) * scale,
        base.dy - h * scale,
      )
      ..cubicTo(
        tip.dx + w * 0.6 * scale,
        base.dy - h * 0.5 * scale,
        base.dx + w * scale,
        base.dy,
        base.dx,
        base.dy + w * 0.5 * scale,
      )
      ..close();
    canvas.drawPath(
      drop(1),
      Paint()
        ..shader = ui.Gradient.linear(
          base,
          tip,
          const [Color(0xFFFF9A2E), Color(0xFFFFC85A), Color(0xFFFFF1C2)],
          const [0, 0.45, 1],
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.25),
    );
    // Bright core and the blue foot of the flame.
    canvas.drawPath(
      drop(0.5),
      Paint()..color = const Color(0xFFFFFBEA),
    );
    canvas.drawCircle(
      base.translate(0, w * 0.1),
      w * 0.35,
      Paint()..color = const Color(0x664A7BFF),
    );
    // The wick.
    canvas.drawLine(
      base.translate(0, w * 0.6),
      base.translate(sway * 0.1, -w * 0.2),
      Paint()
        ..color = const Color(0xFF2A1A10)
        ..strokeWidth = math.max(1, w * 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _LightPainter oldDelegate) =>
      oldDelegate.flame != flame || oldDelegate.seed != seed;
}

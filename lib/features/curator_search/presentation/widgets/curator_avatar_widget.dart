import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/curator_avatar_config.dart';

/// Animation states mirrored from the Rive State Machine (`SM_Curator`).
enum CuratorExpression {
  idle(0),
  listening(1),
  thinking(2),
  happy(3),
  emptyHint(4);

  const CuratorExpression(this.stateIndex);
  final int stateIndex;
}

/// Optional adapter interface to plug a compiled `.riv` StateMachineController
/// without coupling UI screens or widget tests to native Rive runtime hooks.
abstract class CuratorRivePort {
  void setStateIndex(int index);
  void applyConfig(CuratorAvatarConfig config);
}

/// Expressive 60/120fps animated Curator ("Clippy") avatar supporting full
/// physiognomy customization (body, eyes, glasses, hat, accent color).
class CuratorAvatarWidget extends StatefulWidget {
  const CuratorAvatarWidget({
    super.key,
    required this.config,
    this.expression = CuratorExpression.idle,
    this.size = 84,
    this.rivePort,
  });

  final CuratorAvatarConfig config;
  final CuratorExpression expression;
  final double size;
  final CuratorRivePort? rivePort;

  @override
  State<CuratorAvatarWidget> createState() => _CuratorAvatarWidgetState();
}

class _CuratorAvatarWidgetState extends State<CuratorAvatarWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
    widget.rivePort?.applyConfig(widget.config);
    widget.rivePort?.setStateIndex(widget.expression.stateIndex);
  }

  @override
  void didUpdateWidget(covariant CuratorAvatarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config) {
      widget.rivePort?.applyConfig(widget.config);
    }
    if (oldWidget.expression != widget.expression) {
      widget.rivePort?.setStateIndex(widget.expression.stateIndex);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _CuratorVectorPainter(
                config: widget.config,
                expression: widget.expression,
                phase: _controller.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CuratorVectorPainter extends CustomPainter {
  const _CuratorVectorPainter({
    required this.config,
    required this.expression,
    required this.phase,
  });

  final CuratorAvatarConfig config;
  final CuratorExpression expression;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = size.shortestSide * 0.34;
    final accent = config.accentColor;

    final bobAmp = switch (expression) {
      CuratorExpression.happy => 4.5,
      CuratorExpression.thinking => 2.0,
      CuratorExpression.listening => 1.5,
      _ => 2.5,
    };
    final bobDy = math.sin(phase * math.pi * 2) * bobAmp;
    final blink = phase > 0.92;

    canvas.save();
    canvas.translate(cx, cy + bobDy + size.height * 0.04);

    // Subtle soft shadow underneath
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, radius * 1.18),
        width: radius * 1.5,
        height: radius * 0.3,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );

    // 1. Body silhouette
    _paintBody(canvas, radius, accent);

    // 2. Eyes
    _paintEyes(canvas, radius, blink);

    // 3. Glasses
    _paintGlasses(canvas, radius);

    // 4. Hat
    _paintHat(canvas, radius, accent);

    // 5. Thinking orbit dots
    if (expression == CuratorExpression.thinking) {
      for (var i = 0; i < 3; i++) {
        final angle = phase * math.pi * 2 + (i * math.pi * 2 / 3);
        final dotPos = Offset(
          math.cos(angle) * radius * 1.25,
          -radius * 0.9 + math.sin(angle) * 5,
        );
        canvas.drawCircle(
          dotPos,
          3.2,
          Paint()..color = accent.withValues(alpha: 0.85),
        );
      }
    }

    canvas.restore();
  }

  void _paintBody(Canvas canvas, double r, Color accent) {
    final fill = Paint()..color = accent;
    final inner = Paint()..color = const Color(0xFFFDF8EE);
    final stroke = Paint()
      ..color = const Color(0xFF2B2118)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    switch (config.body) {
      case CuratorBodyStyle.owl:
        // Ear tufts
        final earL = Path()
          ..moveTo(-r * 0.75, -r * 0.5)
          ..lineTo(-r * 0.95, -r * 1.05)
          ..lineTo(-r * 0.35, -r * 0.78)
          ..close();
        final earR = Path()
          ..moveTo(r * 0.75, -r * 0.5)
          ..lineTo(r * 0.95, -r * 1.05)
          ..lineTo(r * 0.35, -r * 0.78)
          ..close();
        canvas.drawPath(earL, fill);
        canvas.drawPath(earR, fill);
        canvas.drawCircle(Offset.zero, r, fill);
        canvas.drawCircle(Offset.zero, r, stroke);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, r * 0.24), width: r * 1.15, height: r * 1.05),
          inner,
        );
        // Beak
        final beak = Path()
          ..moveTo(-5, r * 0.02)
          ..lineTo(5, r * 0.02)
          ..lineTo(0, r * 0.22)
          ..close();
        canvas.drawPath(beak, Paint()..color = const Color(0xFFD97706));

      case CuratorBodyStyle.clip:
        // Classic curved paperclip loop
        final clipPaint = Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.26
          ..strokeCap = StrokeCap.round;
        final path = Path()
          ..moveTo(-r * 0.45, r * 0.65)
          ..lineTo(-r * 0.45, -r * 0.55)
          ..arcToPoint(
            Offset(r * 0.45, -r * 0.55),
            radius: Radius.circular(r * 0.45),
          )
          ..lineTo(r * 0.45, r * 0.72)
          ..arcToPoint(
            Offset(-r * 0.25, r * 0.72),
            radius: Radius.circular(r * 0.35),
          )
          ..lineTo(-r * 0.25, -r * 0.22);
        canvas.drawPath(path, clipPaint);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, -r * 0.22), width: r * 1.15, height: r * 0.68),
          inner,
        );

      case CuratorBodyStyle.cat:
        final earL = Path()
          ..moveTo(-r * 0.8, -r * 0.35)
          ..lineTo(-r * 0.85, -r * 1.05)
          ..lineTo(-r * 0.22, -r * 0.82)
          ..close();
        final earR = Path()
          ..moveTo(r * 0.8, -r * 0.35)
          ..lineTo(r * 0.85, -r * 1.05)
          ..lineTo(r * 0.22, -r * 0.82)
          ..close();
        canvas.drawPath(earL, fill);
        canvas.drawPath(earR, fill);
        canvas.drawCircle(Offset.zero, r * 0.94, fill);
        canvas.drawCircle(Offset.zero, r * 0.94, stroke);
        canvas.drawCircle(Offset(0, r * 0.14), r * 0.58, inner);

      case CuratorBodyStyle.book:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 1.8, height: r * 1.9),
          const Radius.circular(8),
        );
        canvas.drawRRect(rect, fill);
        canvas.drawRRect(rect, stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(r * 0.08, 0), width: r * 1.35, height: r * 1.55),
            const Radius.circular(4),
          ),
          inner,
        );
    }
  }

  void _paintEyes(Canvas canvas, double r, bool blink) {
    final leftX = -r * 0.32;
    final rightX = r * 0.32;
    final y = -r * 0.2;

    if (blink) {
      final p = Paint()
        ..color = const Color(0xFF1E1A16)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(leftX - 6, y), Offset(leftX + 6, y), p);
      canvas.drawLine(Offset(rightX - 6, y), Offset(rightX + 6, y), p);
      return;
    }

    final pupilShift = switch (expression) {
      CuratorExpression.listening => const Offset(2, -1),
      CuratorExpression.thinking => const Offset(3, -3),
      CuratorExpression.happy => const Offset(0, -1),
      _ => Offset.zero,
    };

    for (final ex in [leftX, rightX]) {
      final eyeCenter = Offset(ex, y);
      canvas.drawCircle(eyeCenter, r * 0.21, Paint()..color = Colors.white);
      canvas.drawCircle(
        eyeCenter,
        r * 0.21,
        Paint()
          ..color = const Color(0xFF2B2118)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );

      final pupilRadius = switch (config.eyes) {
        CuratorEyeStyle.curious => r * 0.11,
        CuratorEyeStyle.serene => r * 0.085,
        CuratorEyeStyle.focused => r * 0.09,
        CuratorEyeStyle.sparkle => r * 0.115,
      };
      canvas.drawCircle(
        eyeCenter + pupilShift,
        pupilRadius,
        Paint()..color = const Color(0xFF1A1612),
      );
      if (config.eyes == CuratorEyeStyle.sparkle ||
          expression == CuratorExpression.happy) {
        canvas.drawCircle(
          eyeCenter + pupilShift + Offset(-pupilRadius * 0.35, -pupilRadius * 0.35),
          pupilRadius * 0.35,
          Paint()..color = Colors.white,
        );
      }
      if (config.eyes == CuratorEyeStyle.focused) {
        final browY = y - r * 0.26;
        canvas.drawLine(
          Offset(ex - 6, browY),
          Offset(ex + 6, browY + (ex < 0 ? 2 : -2)),
          Paint()
            ..color = const Color(0xFF2B2118)
            ..strokeWidth = 2,
        );
      }
    }
  }

  void _paintGlasses(Canvas canvas, double r) {
    if (config.glasses == CuratorGlassesStyle.none) return;
    final frame = Paint()
      ..color = const Color(0xFF1F2937)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final leftX = -r * 0.32;
    final rightX = r * 0.32;
    final y = -r * 0.2;

    switch (config.glasses) {
      case CuratorGlassesStyle.none:
        break;
      case CuratorGlassesStyle.round:
        canvas.drawCircle(Offset(leftX, y), r * 0.26, frame);
        canvas.drawCircle(Offset(rightX, y), r * 0.26, frame);
        canvas.drawLine(
          Offset(leftX + r * 0.26, y),
          Offset(rightX - r * 0.26, y),
          frame,
        );
      case CuratorGlassesStyle.square:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(leftX, y), width: r * 0.52, height: r * 0.42),
            const Radius.circular(3),
          ),
          frame,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(rightX, y), width: r * 0.52, height: r * 0.42),
            const Radius.circular(3),
          ),
          frame,
        );
        canvas.drawLine(
          Offset(leftX + r * 0.26, y),
          Offset(rightX - r * 0.26, y),
          frame,
        );
      case CuratorGlassesStyle.monocle:
        canvas.drawCircle(Offset(rightX, y), r * 0.27, frame);
        canvas.drawLine(
          Offset(rightX + r * 0.27, y),
          Offset(rightX + r * 0.42, y + r * 0.65),
          frame..strokeWidth = 1.3,
        );
    }
  }

  void _paintHat(Canvas canvas, double r, Color accent) {
    if (config.hat == CuratorHatStyle.none) return;
    final hatFill = Paint()..color = const Color(0xFF27221E);
    final hatTrim = Paint()..color = accent;

    switch (config.hat) {
      case CuratorHatStyle.none:
        break;
      case CuratorHatStyle.gradCap:
        final diamond = Path()
          ..moveTo(0, -r * 1.35)
          ..lineTo(r * 0.95, -r * 1.0)
          ..lineTo(0, -r * 0.72)
          ..lineTo(-r * 0.95, -r * 1.0)
          ..close();
        canvas.drawPath(diamond, hatFill);
        canvas.drawLine(
          Offset(r * 0.78, -r * 0.95),
          Offset(r * 0.85, -r * 0.52),
          hatTrim..strokeWidth = 2.0,
        );
      case CuratorHatStyle.beret:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(-r * 0.1, -r * 0.98),
            width: r * 1.45,
            height: r * 0.55,
          ),
          hatTrim,
        );
      case CuratorHatStyle.wizard:
        final cone = Path()
          ..moveTo(-r * 0.65, -r * 0.85)
          ..lineTo(0, -r * 1.65)
          ..lineTo(r * 0.65, -r * 0.85)
          ..close();
        canvas.drawPath(cone, Paint()..color = const Color(0xFF312E81));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.85),
            width: r * 1.6,
            height: r * 0.25,
          ),
          Paint()..color = const Color(0xFF312E81),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _CuratorVectorPainter oldDelegate) {
    return oldDelegate.config != config ||
        oldDelegate.expression != expression ||
        oldDelegate.phase != phase;
  }
}

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Invisible left-edge strip reacting exclusively to vertical touch drags
/// (`PointerDeviceKind.touch`) so brightness adjustment never conflicts with
/// horizontal page swipes or S Pen stylus strokes.
class EdgeBrightnessGesture extends StatefulWidget {
  const EdgeBrightnessGesture({
    super.key,
    required this.brightness,
    required this.onBrightnessChanged,
    this.edgeWidth = 28.0,
    this.sensitivity = 280.0,
  });

  final double brightness;
  final ValueChanged<double> onBrightnessChanged;
  final double edgeWidth;
  final double sensitivity;

  @override
  State<EdgeBrightnessGesture> createState() => _EdgeBrightnessGestureState();
}

class _EdgeBrightnessGestureState extends State<EdgeBrightnessGesture> {
  bool _dragging = false;
  double? _localBrightness;

  double get _effectiveBrightness =>
      (_localBrightness ?? widget.brightness).clamp(0.2, 1.0);

  @override
  Widget build(BuildContext context) {
    final pct = (_effectiveBrightness * 100).round();

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 0,
          top: 64,
          bottom: 64,
          width: widget.edgeWidth,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            supportedDevices: const {PointerDeviceKind.touch},
            onVerticalDragStart: (_) {
              setState(() {
                _dragging = true;
                _localBrightness = widget.brightness;
              });
            },
            onVerticalDragUpdate: (details) {
              final next =
                  (_effectiveBrightness - details.delta.dy / widget.sensitivity)
                      .clamp(0.2, 1.0);
              setState(() => _localBrightness = next);
              widget.onBrightnessChanged(next);
            },
            onVerticalDragEnd: (_) => setState(() {
              _dragging = false;
              _localBrightness = null;
            }),
            onVerticalDragCancel: () => setState(() {
              _dragging = false;
              _localBrightness = null;
            }),
            child: const SizedBox.expand(),
          ),
        ),
        if (_dragging)
          Positioned(
            left: widget.edgeWidth + 12,
            top: 96,
            child: IgnorePointer(
              child: Material(
                color: Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.brightness_6_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$pct%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

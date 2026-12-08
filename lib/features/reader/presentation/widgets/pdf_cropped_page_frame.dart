import 'package:material_ui/material_ui.dart';

/// Displays [child] (PDF page image + normalized `[0..1]` overlay stack) zoomed
/// and clipped to [visibleRect] (`[0..1] × [0..1]`, Y-down) while keeping all
/// pointer hit-tests and overlay alignment strictly in full-page `[0..1]` space.
class PdfCroppedPageFrame extends StatelessWidget {
  const PdfCroppedPageFrame({
    super.key,
    required this.fullAspectRatio,
    required this.visibleRect,
    required this.child,
  });

  final double fullAspectRatio;
  final Rect visibleRect;
  final Widget child;

  static const Rect _fullUnit = Rect.fromLTRB(0.0, 0.0, 1.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final safeAspect = fullAspectRatio > 0 ? fullAspectRatio : (612.0 / 792.0);
    final isUnclipped = (visibleRect.left - _fullUnit.left).abs() < 1e-4 &&
        (visibleRect.top - _fullUnit.top).abs() < 1e-4 &&
        (visibleRect.right - _fullUnit.right).abs() < 1e-4 &&
        (visibleRect.bottom - _fullUnit.bottom).abs() < 1e-4;

    if (isUnclipped) {
      return AspectRatio(
        aspectRatio: safeAspect,
        child: child,
      );
    }

    final widthRatio = visibleRect.width.clamp(0.05, 1.0);
    final heightRatio = visibleRect.height.clamp(0.05, 1.0);
    final croppedAspect = safeAspect * (widthRatio / heightRatio);

    return AspectRatio(
      aspectRatio: croppedAspect,
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewportW = constraints.maxWidth;
            final viewportH = constraints.maxHeight;
            if (viewportW <= 0 || viewportH <= 0) {
              return const SizedBox.shrink();
            }

            final fullW = viewportW / widthRatio;
            final fullH = viewportH / heightRatio;
            final dx = -visibleRect.left * fullW;
            final dy = -visibleRect.top * fullH;

            return OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: fullW,
              maxWidth: fullW,
              minHeight: fullH,
              maxHeight: fullH,
              child: Transform.translate(
                offset: Offset(dx, dy),
                child: SizedBox(
                  width: fullW,
                  height: fullH,
                  child: child,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

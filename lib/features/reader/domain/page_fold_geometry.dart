import 'dart:math' as math;
import 'dart:ui';

/// Flat fold of one book sheet, hinged at the spine and lifted by an outer
/// corner, the way a printed page is turned: the lifted part lies flat over
/// the rest of the sheet, with no curl.
///
/// Coordinates are those of the viewport. The sheet is the right half of the
/// viewport in a double-page spread, or the whole viewport for a single page,
/// and the geometry is always that of a forward turn: a backward turn plays
/// it in reverse.
class PageFoldGeometry {
  PageFoldGeometry({
    required Size size,
    required bool isDoublePage,
    required double turn,
    this.fromTopCorner = false,
    double dragOffsetY = 0,
  })  : sheet = isDoublePage
            ? Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height)
            : Offset.zero & size,
        _isDoublePage = isDoublePage {
    final t = turn.clamp(0.0, 1.0);
    final width = sheet.width;
    final height = sheet.height;
    final cornerY = fromTopCorner ? 0.0 : height;
    corner = Offset(sheet.right, cornerY);

    // The corner travels to its mirror across the spine, rising on the way:
    // the fold starts diagonal and straightens as the sheet goes over.
    final lift = math.min(height * 0.28, width * 0.6) * math.sin(math.pi * t);
    var y = (fromTopCorner ? cornerY + lift : cornerY - lift) + dragOffsetY;
    y = fromTopCorner ? math.max(0, y) : math.min(height, y);
    var point = Offset(sheet.right - 2 * width * t, y);

    // Paper does not stretch: the corner stays within reach of the spine.
    final hinge = Offset(sheet.left, cornerY);
    final farHinge = Offset(sheet.left, height - cornerY);
    point = _keepWithin(point, hinge, width);
    point = _keepWithin(
      point,
      farHinge,
      math.sqrt(width * width + height * height),
    );
    liftedCorner = point;

    final toCorner = corner - point;
    final distance = toCorner.distance;
    isFolded = distance > 0.5;
    normal = isFolded ? toCorner / distance : const Offset(1, 0);
    foldCenter = (corner + point) / 2;
  }

  /// Area of the sheet, before it moves.
  final Rect sheet;

  /// Whether the fold starts at the top outer corner.
  final bool fromTopCorner;

  final bool _isDoublePage;

  /// Outer corner of the sheet lying flat.
  late final Offset corner;

  /// Where that corner is now.
  late final Offset liftedCorner;

  /// Point on the fold line, halfway between [corner] and [liftedCorner].
  late final Offset foldCenter;

  /// Unit normal of the fold line, pointing to the lifted side.
  late final Offset normal;

  /// False while the sheet still lies flat.
  late final bool isFolded;

  double _side(Offset p) =>
      (p.dx - foldCenter.dx) * normal.dx + (p.dy - foldCenter.dy) * normal.dy;

  /// Mirror image of [p] across the fold line.
  Offset reflect(Offset p) => p - normal * (2 * _side(p));

  /// Part of the sheet still lying flat, showing the current page.
  List<Offset> get flatPart =>
      isFolded ? _clipSheet(keepLifted: false) : _corners(sheet);

  /// Part of the sheet's place uncovered by the fold, showing what is below.
  List<Offset> get uncoveredPart =>
      isFolded ? _clipSheet(keepLifted: true) : const [];

  /// The lifted part, folded flat: the back of the sheet.
  List<Offset> get flap => [for (final p in uncoveredPart) reflect(p)];

  /// The fold line where it crosses the sheet.
  List<Offset> get crease => [
        for (final p in uncoveredPart)
          if (_side(p).abs() < 1e-3) p,
      ];

  /// Affine transform, as `[a, b, c, d, tx, ty]` mapping `(x, y)` to
  /// `(a·x + c·y + tx, b·x + d·y + ty)`, that lays page content on [flap].
  ///
  /// In a spread it places the next spread's left page, which is the back of
  /// the sheet, so the flap lands exactly on it. For a single page it shows
  /// the current page seen through the paper from behind.
  List<double> get flapContentTransform {
    final nx = normal.dx;
    final ny = normal.dy;
    // Reflection across the fold line: X' = (I − 2nnᵀ)X + 2(M·n)n.
    final a = 1 - 2 * nx * nx;
    final b = -2 * nx * ny;
    final d = 1 - 2 * ny * ny;
    final k = 2 * (foldCenter.dx * nx + foldCenter.dy * ny);
    final tx = k * nx;
    final ty = k * ny;
    if (!_isDoublePage) return [a, b, b, d, tx, ty];
    // Back of a spread's sheet: mirror across the spine (x → 2s − x) first.
    final s2 = 2 * sheet.left;
    return [-a, -b, b, d, a * s2 + tx, b * s2 + ty];
  }

  List<Offset> _clipSheet({required bool keepLifted}) {
    bool keep(double side) => keepLifted ? side > 0 : side <= 0;
    final input = _corners(sheet);
    final output = <Offset>[];
    for (var i = 0; i < input.length; i++) {
      final current = input[i];
      final next = input[(i + 1) % input.length];
      final sc = _side(current);
      final sn = _side(next);
      if (keep(sc)) output.add(current);
      if ((sc > 0) != (sn > 0) && sc != sn) {
        final t = sc / (sc - sn);
        output.add(Offset.lerp(current, next, t)!);
      }
    }
    return output;
  }

  static List<Offset> _corners(Rect r) =>
      [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];

  static Offset _keepWithin(Offset p, Offset center, double radius) {
    final delta = p - center;
    final distance = delta.distance;
    if (distance <= radius || distance == 0) return p;
    return center + delta * (radius / distance);
  }
}

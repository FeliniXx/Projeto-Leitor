import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

/// Active interaction mode in the PDF reader annotation toolbar.
enum AnnotationToolMode {
  /// Standard reading/panning/zooming (S Pen can still annotate when stylus-only is enabled).
  navigate,

  /// Hybrid S Pen: automatically switches between Magnetic Highlight (text) & Free Ink (margin).
  hybridPen,

  /// Dedicated eraser tool (also triggered automatically by S Pen side button).
  eraser,

  /// Tap anywhere on a page to drop a normalized digital sticky note.
  stickyNote,
}

/// A single sampled point from an S Pen stroke.
class InkPoint {
  const InkPoint({
    required this.offset,
    required this.pressure,
    required this.timestamp,
  });

  /// Position in **normalized page coordinates** `[0, 1] × [0, 1]`.
  /// `(0, 0)` = top-left of the page, `(1, 1)` = bottom-right.
  final Offset offset;

  /// Stylus pressure `0.0–1.0` (`1.0` if device does not report pressure).
  final double pressure;

  /// Milliseconds since epoch when the point was sampled.
  final int timestamp;

  Map<String, dynamic> toJson() => {
        'x': offset.dx,
        'y': offset.dy,
        'p': pressure,
        't': timestamp,
      };

  factory InkPoint.fromJson(Map<String, dynamic> j) => InkPoint(
        offset: Offset((j['x'] as num).toDouble(), (j['y'] as num).toDouble()),
        pressure: (j['p'] as num).toDouble(),
        timestamp: (j['t'] as num).toInt(),
      );
}

/// A complete freehand stylus stroke persisted in `Annotations.geometryJson`.
class InkStroke {
  const InkStroke({
    required this.points,
    required this.colorHex,
    required this.baseWidth,
    this.opacity = 1.0,
  });

  final List<InkPoint> points;
  final String colorHex;
  final double baseWidth;
  final double opacity;

  /// Bounding rectangle of all points in normalized page coordinates `[0, 1]×[0, 1]`.
  Rect get bounds {
    if (points.isEmpty) return Rect.zero;
    var minX = points.first.offset.dx;
    var minY = points.first.offset.dy;
    var maxX = minX;
    var maxY = minY;
    for (final p in points) {
      minX = math.min(minX, p.offset.dx);
      minY = math.min(minY, p.offset.dy);
      maxX = math.max(maxX, p.offset.dx);
      maxY = math.max(maxY, p.offset.dy);
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  String toGeometryJson() {
    return jsonEncode({
      'v': 1,
      'type': 'freehand_ink',
      'color': colorHex,
      'width': baseWidth,
      'opacity': opacity,
      'pts': points.map((p) => p.toJson()).toList(),
    });
  }

  static InkStroke fromGeometryJson(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    return InkStroke(
      colorHex: m['color'] as String,
      baseWidth: (m['width'] as num).toDouble(),
      opacity: (m['opacity'] as num?)?.toDouble() ?? 1.0,
      points: (m['pts'] as List)
          .map((e) => InkPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Modulates width smoothly from `0.4 * baseWidth` (light touch) to
  /// `1.4 * baseWidth` (firm S Pen press), clamped to `[0.6, 12.0]`.
  static double widthForPressure(double baseWidth, double pressure) {
    final clampedP = pressure.clamp(0.0, 1.0);
    return (baseWidth * (0.4 + 1.0 * clampedP)).clamp(0.6, 12.0);
  }

  /// Builds a smooth quadratic Bézier [Path] scaled to [pageSize].
  Path buildPath(Size pageSize) {
    if (points.isEmpty) return Path();
    final path = Path();
    final scaled = points
        .map(
          (p) => Offset(
            p.offset.dx * pageSize.width,
            p.offset.dy * pageSize.height,
          ),
        )
        .toList();

    path.moveTo(scaled.first.dx, scaled.first.dy);
    if (scaled.length == 1) {
      path.lineTo(scaled.first.dx, scaled.first.dy);
      return path;
    }

    for (var i = 0; i < scaled.length - 1; i++) {
      final mid = Offset(
        (scaled[i].dx + scaled[i + 1].dx) / 2,
        (scaled[i].dy + scaled[i + 1].dy) / 2,
      );
      path.quadraticBezierTo(scaled[i].dx, scaled[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(scaled.last.dx, scaled.last.dy);
    return path;
  }
}

/// Snapped magnetic text highlight persisted in `Annotations.geometryJson`.
class MagneticHighlightGeometry {
  const MagneticHighlightGeometry({
    required this.normalizedRects,
    required this.colorHex,
    this.opacity = 0.36,
    this.extractedText,
  });

  /// Snapped highlight rectangles in normalized page coordinates `[0,1]×[0,1]` (Y-down).
  final List<Rect> normalizedRects;
  final String colorHex;
  final double opacity;
  final String? extractedText;

  Rect get bounds {
    if (normalizedRects.isEmpty) return Rect.zero;
    var minX = normalizedRects.first.left;
    var minY = normalizedRects.first.top;
    var maxX = normalizedRects.first.right;
    var maxY = normalizedRects.first.bottom;
    for (final r in normalizedRects.skip(1)) {
      minX = math.min(minX, r.left);
      minY = math.min(minY, r.top);
      maxX = math.max(maxX, r.right);
      maxY = math.max(maxY, r.bottom);
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  String toGeometryJson() {
    return jsonEncode({
      'v': 1,
      'type': 'magnetic_highlight',
      'color': colorHex,
      'opacity': opacity,
      if (extractedText != null) 'text': extractedText,
      'rects': normalizedRects
          .map(
            (r) => {
              'l': r.left,
              't': r.top,
              'r': r.right,
              'b': r.bottom,
            },
          )
          .toList(),
    });
  }

  static MagneticHighlightGeometry fromGeometryJson(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    final rawRects = (m['rects'] as List).cast<Map<String, dynamic>>();
    return MagneticHighlightGeometry(
      colorHex: m['color'] as String,
      opacity: (m['opacity'] as num?)?.toDouble() ?? 0.36,
      extractedText: m['text'] as String?,
      normalizedRects: rawRects
          .map(
            (r) => Rect.fromLTRB(
              (r['l'] as num).toDouble(),
              (r['t'] as num).toDouble(),
              (r['r'] as num).toDouble(),
              (r['b'] as num).toDouble(),
            ),
          )
          .toList(),
    );
  }
}

/// Parses `#RRGGBB` or `#AARRGGBB` hex string safely to [Color].
Color parseAnnotationHexColor(
  String hex, {
  Color fallback = const Color(0xFFFFEB3B),
}) {
  final clean = hex.replaceFirst('#', '').trim();
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  } else if (clean.length == 8) {
    final val = int.tryParse(clean, radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

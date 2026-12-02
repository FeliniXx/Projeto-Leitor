import 'dart:math' as math;
import 'dart:ui';

/// A 2D point in **PDF page space** (origin bottom-left, Y-axis up, points).
class TextPoint {
  const TextPoint(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TextPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'TextPoint($x, $y)';
}

/// Rectangle in **PDF page space** (origin bottom-left, Y-axis up: [top] >= [bottom]).
class TextRect {
  const TextRect(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool get isEmpty => left >= right || top <= bottom;
  bool get isNotEmpty => !isEmpty;
  double get width => right - left;
  double get height => top - bottom;
  double get centerX => (left + right) / 2;
  double get centerY => (top + bottom) / 2;

  bool containsXy(double x, double y, {double margin = 0}) =>
      x >= left - margin &&
      x <= right + margin &&
      y >= bottom - margin &&
      y <= top + margin;

  bool containsPoint(TextPoint pt, {double margin = 0}) =>
      containsXy(pt.x, pt.y, margin: margin);

  TextRect merge(TextRect other) {
    return TextRect(
      math.min(left, other.left),
      math.max(top, other.top),
      math.max(right, other.right),
      math.min(bottom, other.bottom),
    );
  }

  bool overlaps(TextRect other) =>
      left < other.right &&
      right > other.left &&
      top > other.bottom &&
      bottom < other.top;

  /// Converts this PDF-space rect (Y-up) into normalized Flutter UI space `[0,1]×[0,1]` (Y-down).
  Rect toNormalized(double pageWidth, double pageHeight) {
    if (pageWidth <= 0 || pageHeight <= 0) return Rect.zero;
    return Rect.fromLTRB(
      (left / pageWidth).clamp(0.0, 1.0),
      (1.0 - top / pageHeight).clamp(0.0, 1.0),
      (right / pageWidth).clamp(0.0, 1.0),
      (1.0 - bottom / pageHeight).clamp(0.0, 1.0),
    );
  }

  /// Reconstructs a PDF-space rect (Y-up) from a normalized UI rect `[0,1]×[0,1]` (Y-down).
  static TextRect fromNormalized(
    Rect norm,
    double pageWidth,
    double pageHeight,
  ) {
    return TextRect(
      norm.left * pageWidth,
      (1.0 - norm.top) * pageHeight,
      norm.right * pageWidth,
      (1.0 - norm.bottom) * pageHeight,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TextRect &&
          other.left == left &&
          other.top == top &&
          other.right == right &&
          other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'TextRect(l:$left, t:$top, r:$right, b:$bottom)';
}

/// Pure representation of a text fragment (word or run) on a PDF page.
class TextFragmentBox {
  const TextFragmentBox({
    required this.text,
    required this.bounds,
    this.charRects = const [],
  });

  final String text;
  final TextRect bounds;

  /// Optional per-character rects; used to avoid false corner hits on tilted OCR lines
  /// and to snap magnetic highlights tightly to word boundaries.
  final List<TextRect> charRects;
}

/// A single column-isolated line of text built from adjacent [TextFragmentBox]es.
class TextLineHit {
  const TextLineHit({
    required this.lineIndex,
    required this.columnIndex,
    required this.lineBounds,
    required this.fragments,
    this.matchedFragments = const [],
  });

  /// Sequential index of this column-line segment within the page (top → bottom).
  final int lineIndex;

  /// Column band index (0 for single-column or left column, 1 for right column, etc.).
  final int columnIndex;

  /// Merged bounding rectangle of THIS column-line segment (never crosses column gutters).
  final TextRect lineBounds;

  /// Ordered fragments (left → right) belonging to this column-line segment.
  final List<TextFragmentBox> fragments;

  /// Specific fragments matched during a [TextLineIndex.hitTest] query.
  final List<TextFragmentBox> matchedFragments;

  String get text =>
      fragments.map((f) => f.text.trim()).where((s) => s.isNotEmpty).join(' ');
}

/// Output of snapping a magnetic highlighter gesture to the indexed text lines.
class MagneticHighlightResult {
  const MagneticHighlightResult({
    required this.rects,
    required this.extractedText,
  });

  /// Snapped PDF-space highlight rectangles, split cleanly per column-line.
  final List<TextRect> rects;

  /// Extracted text covered by the snapped highlight.
  final String extractedText;
}

class _LineChain {
  _LineChain(TextFragmentBox first)
      : fragments = [first],
        mergedBounds = first.bounds;

  final List<TextFragmentBox> fragments;
  TextRect mergedBounds;

  TextFragmentBox get tail => fragments.last;

  void add(TextFragmentBox f) {
    fragments.add(f);
    mergedBounds = mergedBounds.merge(f.bounds);
  }

  /// Estimates baseline Y at [x] using the rightmost two fragments (handles skewed lines).
  double expectedCenterYAt(double x) {
    if (fragments.length == 1) return tail.bounds.centerY;
    final prev = fragments[fragments.length - 2].bounds;
    final last = tail.bounds;
    final dx = last.centerX - prev.centerX;
    if (dx.abs() < 1e-3) return last.centerY;
    // Clamp skew slope to ~14 degrees (0.25) so outliers don't run away.
    final slope = ((last.centerY - prev.centerY) / dx).clamp(-0.25, 0.25);
    return last.centerY + slope * (x - last.centerX);
  }
}

/// Spatial index of text-line bounding boxes on a single PDF page.
///
/// Handles:
/// - **Multi-column layouts**: fragments separated horizontally by more than
///   `max(columnGapThreshold, avgLineHeight * 1.6)` form separate [TextLineHit]
///   segments so highlights never bleed across column gutters.
/// - **Skewed / tilted OCR lines**: chains horizontally adjacent fragments using
///   tail baseline continuity & clamped local slope rather than comparing strictly
///   against the first fragment on the line; uses `charRects` when present for
///   exact hit testing without false AABB corner triggers.
/// - **Coordinate system**: PDF page space (origin bottom-left, Y up).
class TextLineIndex {
  TextLineIndex({
    required List<TextFragmentBox> fragments,
    this.lineGapThreshold = 2.0,
    this.columnGapThreshold = 18.0,
  }) {
    _buildIndex(fragments);
  }

  final double lineGapThreshold;
  final double columnGapThreshold;

  final List<TextLineHit> _lines = [];

  List<TextLineHit> get lines => List.unmodifiable(_lines);

  void _buildIndex(List<TextFragmentBox> fragments) {
    final valid = fragments.where((f) => f.bounds.isNotEmpty).toList();
    if (valid.isEmpty) return;

    // Sort left-to-right, then top-to-bottom for deterministic horizontal chaining.
    valid.sort((a, b) {
      final cmpX = a.bounds.left.compareTo(b.bounds.left);
      if (cmpX != 0) return cmpX;
      return b.bounds.centerY.compareTo(a.bounds.centerY);
    });

    final chains = <_LineChain>[];

    for (final frag in valid) {
      _LineChain? bestChain;
      var bestScore = double.infinity;

      for (final chain in chains) {
        final tail = chain.tail;
        final minH = math.min(frag.bounds.height, tail.bounds.height);
        final maxH = math.max(frag.bounds.height, tail.bounds.height);
        final minW = math.min(frag.bounds.width, tail.bounds.width);

        final xGap = frag.bounds.left - tail.bounds.right;
        final maxColGap = math.max(columnGapThreshold, maxH * 1.6);

        // Must progress left-to-right (allowing slight kerning overlap, but not stacked).
        if (xGap < -minW * 0.25 || xGap > maxColGap) continue;

        final expectedY = chain.expectedCenterYAt(frag.bounds.centerX);
        final yDiff = (frag.bounds.centerY - expectedY).abs();
        final maxYDiff = math.max(lineGapThreshold, minH * 0.55);

        if (yDiff <= maxYDiff) {
          final score = yDiff + math.max(0.0, xGap) * 0.05;
          if (score < bestScore) {
            bestScore = score;
            bestChain = chain;
          }
        }
      }

      if (bestChain != null) {
        bestChain.add(frag);
      } else {
        chains.add(_LineChain(frag));
      }
    }

    // Sort top-to-bottom within reading order, tie-breaking left-to-right.
    chains.sort((a, b) {
      final cyA = a.mergedBounds.centerY;
      final cyB = b.mergedBounds.centerY;
      if ((cyA - cyB).abs() > math.max(lineGapThreshold, 4.0)) {
        return cyB.compareTo(cyA);
      }
      return a.mergedBounds.left.compareTo(b.mergedBounds.left);
    });

    // Cluster X-left positions into column bands separated by > columnGapThreshold.
    final colStarts = <double>[];
    for (final c in chains) {
      final matched = colStarts
          .any((s) => (s - c.mergedBounds.left).abs() <= columnGapThreshold);
      if (!matched) colStarts.add(c.mergedBounds.left);
    }
    colStarts.sort();

    for (var i = 0; i < chains.length; i++) {
      final chain = chains[i];
      var colIdx = 0;
      var bestDist = double.infinity;
      for (var c = 0; c < colStarts.length; c++) {
        final d = (chain.mergedBounds.left - colStarts[c]).abs();
        if (d < bestDist) {
          bestDist = d;
          colIdx = c;
        }
      }
      _lines.add(
        TextLineHit(
          lineIndex: i,
          columnIndex: colIdx,
          lineBounds: chain.mergedBounds,
          fragments: List.unmodifiable(chain.fragments),
        ),
      );
    }
  }

  /// Returns column-isolated [TextLineHit] entries touched by [point] within [tolerance].
  List<TextLineHit> hitTest(TextPoint point, {double tolerance = 4.0}) {
    final result = <TextLineHit>[];
    for (final line in _lines) {
      if (!line.lineBounds.containsXy(point.x, point.y, margin: tolerance)) {
        continue;
      }

      final matched = <TextFragmentBox>[];
      for (final frag in line.fragments) {
        if (!frag.bounds.containsXy(point.x, point.y, margin: tolerance)) {
          continue;
        }
        // For skewed/multi-char fragments with charRects, verify exact char hit so
        // empty corners of a tilted line's AABB don't falsely trigger magnetic mode.
        if (frag.charRects.isNotEmpty) {
          final hitChar = frag.charRects.any(
            (c) => c.containsXy(point.x, point.y, margin: tolerance),
          );
          if (!hitChar) continue;
        }
        matched.add(frag);
      }

      if (matched.isNotEmpty) {
        result.add(
          TextLineHit(
            lineIndex: line.lineIndex,
            columnIndex: line.columnIndex,
            lineBounds: line.lineBounds,
            fragments: matched,
            matchedFragments: matched,
          ),
        );
      }
    }
    return result;
  }

  /// Snaps a stylus highlight gesture ([strokePoints] in PDF coords) onto column-safe
  /// text bounds, preventing highlights from crossing into neighboring columns.
  MagneticHighlightResult? snapHighlight(
    List<TextPoint> strokePoints, {
    double tolerance = 8.0,
  }) {
    if (strokePoints.isEmpty || _lines.isEmpty) return null;

    final start = strokePoints.first;
    final startHits = hitTest(start, tolerance: tolerance);
    if (startHits.isEmpty) return null;

    final anchorLine = _lines[startHits.first.lineIndex];

    var minX = start.x;
    var maxX = start.x;
    var minY = start.y;
    var maxY = start.y;
    for (final p in strokePoints) {
      minX = math.min(minX, p.x);
      maxX = math.max(maxX, p.x);
      minY = math.min(minY, p.y);
      maxY = math.max(maxY, p.y);
    }

    // Collect lines within the stroke's Y span that stay within the anchor column's X band
    // so vertical drags down Column 1 never highlight Column 2.
    final coveredLines = <TextLineHit>[];
    for (final line in _lines) {
      final yOverlapsStroke = line.lineBounds.bottom - tolerance <= maxY &&
          line.lineBounds.top + tolerance >= minY;
      if (!yOverlapsStroke) continue;

      final sameColumnBand =
          line.lineBounds.left <= anchorLine.lineBounds.right + columnGapThreshold &&
              line.lineBounds.right >= anchorLine.lineBounds.left - columnGapThreshold;
      final strokeDirectlyCrossesLine =
          line.lineBounds.left - tolerance <= maxX &&
              line.lineBounds.right + tolerance >= minX;

      if (sameColumnBand && strokeDirectlyCrossesLine) {
        coveredLines.add(line);
      }
    }

    if (coveredLines.isEmpty) {
      coveredLines.add(anchorLine);
    }

    final snappedRects = <TextRect>[];
    final textBuffer = <String>[];
    final end = strokePoints.last;
    final isSingleLine = coveredLines.length == 1;

    for (var i = 0; i < coveredLines.length; i++) {
      final line = coveredLines[i];
      double segMinX;
      double segMaxX;

      if (isSingleLine) {
        segMinX = minX - tolerance;
        segMaxX = maxX + tolerance;
      } else if (i == 0) {
        segMinX = (start.y >= end.y ? start.x : end.x) - tolerance;
        segMaxX = line.lineBounds.right;
      } else if (i == coveredLines.length - 1) {
        segMinX = line.lineBounds.left;
        segMaxX = (start.y >= end.y ? end.x : start.x) + tolerance;
      } else {
        segMinX = line.lineBounds.left;
        segMaxX = line.lineBounds.right;
      }

      final selectedFrags = <TextFragmentBox>[];
      final charBoxes = <TextRect>[];
      for (final frag in line.fragments) {
        if (frag.bounds.right >= segMinX && frag.bounds.left <= segMaxX) {
          selectedFrags.add(frag);
          if (frag.charRects.isNotEmpty) {
            for (final c in frag.charRects) {
              if (c.right >= segMinX && c.left <= segMaxX) {
                charBoxes.add(c);
              }
            }
          } else {
            charBoxes.add(frag.bounds);
          }
        }
      }

      if (charBoxes.isNotEmpty) {
        var merged = charBoxes.first;
        for (final box in charBoxes.skip(1)) {
          merged = merged.merge(box);
        }
        snappedRects.add(merged);
        final lineTxt = selectedFrags
            .map((f) => f.text.trim())
            .where((t) => t.isNotEmpty)
            .join(' ');
        if (lineTxt.isNotEmpty) textBuffer.add(lineTxt);
      }
    }

    if (snappedRects.isEmpty) return null;
    return MagneticHighlightResult(
      rects: snappedRects,
      extractedText: textBuffer.join(' '),
    );
  }
}

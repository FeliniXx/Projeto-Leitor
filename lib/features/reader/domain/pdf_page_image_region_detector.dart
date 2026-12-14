import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Result of analyzing a rendered PDF page raster for figures, photos, charts,
/// or naturally dark decorative layouts that should not be color-inverted.
class PageVisualAnalysis {
  const PageVisualAnalysis({
    this.imageRegions = const [],
    this.isAlreadyDarkPage = false,
  });

  /// Normalized `[0..1] × [0..1]` (Y-down) rectangles containing graphics that
  /// should keep their original colors in night/high-contrast reading modes.
  final List<Rect> imageRegions;

  /// True when the page perimeter itself is dark (e.g. dark covers/inserts),
  /// meaning inverting the page would turn it into a blinding white sheet.
  final bool isAlreadyDarkPage;
}

/// Pure-Dart heuristic detector locating color photos, grayscale shaded
/// figures, and non-text diagrams on rasterized PDF pages so dark-mode filters
/// invert text and paper without corrupting illustrations.
class PdfPageImageRegionDetector {
  const PdfPageImageRegionDetector._();

  static PageVisualAnalysis detectFromRgba({
    required Uint8List rgbaBytes,
    required int width,
    required int height,
    List<Rect> normalizedTextLineRects = const [],
  }) {
    if (width < 4 || height < 4 || rgbaBytes.length < width * height * 4) {
      return const PageVisualAnalysis();
    }

    final borderLum = _estimateBorderLuminance(rgbaBytes, width, height);
    if (borderLum < 0.22) {
      return const PageVisualAnalysis(isAlreadyDarkPage: true);
    }

    final expandedTextRects = normalizedTextLineRects
        .where((r) => !r.isEmpty && r.width > 0 && r.height > 0)
        .map(
          (r) => Rect.fromLTRB(
            (r.left - 0.012).clamp(0.0, 1.0),
            (r.top - 0.012).clamp(0.0, 1.0),
            (r.right + 0.012).clamp(0.0, 1.0),
            (r.bottom + 0.012).clamp(0.0, 1.0),
          ),
        )
        .toList(growable: false);

    final gridW = math.min(width, 48);
    final gridH = math.min(height, 64);
    final totalCells = gridW * gridH;
    final graphic = List<bool>.filled(totalCells, false);
    final strongGraphic = List<bool>.filled(totalCells, false);
    final chromaticCell = List<bool>.filled(totalCells, false);

    for (var gy = 0; gy < gridH; gy++) {
      final y0 = (gy * height) ~/ gridH;
      final y1 = math.max(y0 + 1, ((gy + 1) * height) ~/ gridH);
      final centerY = (gy + 0.5) / gridH;

      for (var gx = 0; gx < gridW; gx++) {
        final x0 = (gx * width) ~/ gridW;
        final x1 = math.max(x0 + 1, ((gx + 1) * width) ~/ gridW);
        final centerX = (gx + 0.5) / gridW;

        var pixelCount = 0;
        var sumChroma = 0;
        var maxChroma = 0;
        var nonBgCount = 0;
        var midToneCount = 0;

        for (var y = y0; y < y1; y++) {
          final rowBase = y * width * 4;
          for (var x = x0; x < x1; x++) {
            final idx = rowBase + x * 4;
            final a = rgbaBytes[idx + 3];
            if (a < 16) continue;
            final r = rgbaBytes[idx];
            final g = rgbaBytes[idx + 1];
            final b = rgbaBytes[idx + 2];
            pixelCount++;

            final maxRgb = math.max(r, math.max(g, b));
            final minRgb = math.min(r, math.min(g, b));
            final chroma = maxRgb - minRgb;
            sumChroma += chroma;
            if (chroma > maxChroma) maxChroma = chroma;

            final lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0;
            final lumDiff = (lum - borderLum).abs();
            if (lumDiff > 0.14 || chroma >= 24) {
              nonBgCount++;
            }
            if (lum >= 0.15 && lum <= 0.82 && lumDiff > 0.12) {
              midToneCount++;
            }
          }
        }

        if (pixelCount == 0) continue;

        final avgChroma = sumChroma / pixelCount;
        final nonBgRatio = nonBgCount / pixelCount;
        final midToneRatio = midToneCount / pixelCount;

        final isChromatic = maxChroma >= 28 || avgChroma >= 22;
        final isShadedPhoto = nonBgRatio >= 0.62 && midToneRatio >= 0.35;

        var isNonTextFigure = false;
        if (expandedTextRects.isNotEmpty && nonBgRatio >= 0.20) {
          final center = Offset(centerX, centerY);
          var insideText = false;
          for (final rect in expandedTextRects) {
            if (rect.contains(center)) {
              insideText = true;
              break;
            }
          }
          isNonTextFigure = !insideText;
        }

        if (isChromatic || isShadedPhoto || isNonTextFigure) {
          final cellIndex = gy * gridW + gx;
          graphic[cellIndex] = true;
          chromaticCell[cellIndex] = isChromatic;
          strongGraphic[cellIndex] = isChromatic || isShadedPhoto;
        }
      }
    }

    final visited = List<bool>.filled(totalCells, false);
    final rawBoxes = <_CandidateBox>[];
    final queue = Queue<int>();

    for (var start = 0; start < totalCells; start++) {
      if (!graphic[start] || visited[start]) continue;
      visited[start] = true;
      queue.add(start);

      var minGx = gridW;
      var minGy = gridH;
      var maxGx = 0;
      var maxGy = 0;
      var hasStrong = false;
      var hasChromatic = false;

      while (queue.isNotEmpty) {
        final curr = queue.removeFirst();
        final cx = curr % gridW;
        final cy = curr ~/ gridW;
        if (cx < minGx) minGx = cx;
        if (cx > maxGx) maxGx = cx;
        if (cy < minGy) minGy = cy;
        if (cy > maxGy) maxGy = cy;
        if (strongGraphic[curr]) hasStrong = true;
        if (chromaticCell[curr]) hasChromatic = true;

        for (var dy = -1; dy <= 1; dy++) {
          final ny = cy + dy;
          if (ny < 0 || ny >= gridH) continue;
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = cx + dx;
            if (nx < 0 || nx >= gridW) continue;
            final nIdx = ny * gridW + nx;
            if (graphic[nIdx] && !visited[nIdx]) {
              visited[nIdx] = true;
              queue.add(nIdx);
            }
          }
        }
      }

      rawBoxes.add(
        _CandidateBox(
          rect: Rect.fromLTRB(
            minGx / gridW,
            minGy / gridH,
            (maxGx + 1) / gridW,
            (maxGy + 1) / gridH,
          ),
          isStrong: hasStrong,
          isChromatic: hasChromatic,
        ),
      );
    }

    if (rawBoxes.isEmpty) {
      return const PageVisualAnalysis();
    }

    final merged = _mergeAdjacentBoxes(rawBoxes, gapThreshold: 0.03);
    final accepted = <Rect>[];

    for (final box in merged) {
      final r = box.rect;
      final w = r.width;
      final h = r.height;
      final area = w * h;

      final keep = box.isStrong
          ? ((w >= 0.06 && h >= 0.045 && area >= 0.0045) ||
              (box.isChromatic && area >= 0.0025))
          : (w >= 0.09 &&
              h >= 0.06 &&
              (h / w) > 0.025 &&
              (w / h) > 0.025);
      if (!keep) continue;

      if (box.isStrong && area > 0.72) {
        return const PageVisualAnalysis(
          imageRegions: [Rect.fromLTRB(0.0, 0.0, 1.0, 1.0)],
        );
      }

      accepted.add(
        Rect.fromLTRB(
          (r.left - 0.006).clamp(0.0, 1.0),
          (r.top - 0.006).clamp(0.0, 1.0),
          (r.right + 0.006).clamp(0.0, 1.0),
          (r.bottom + 0.006).clamp(0.0, 1.0),
        ),
      );
    }

    return PageVisualAnalysis(
      imageRegions: List<Rect>.unmodifiable(accepted),
    );
  }

  static double _estimateBorderLuminance(
    Uint8List rgba,
    int width,
    int height,
  ) {
    final borderDepth = math.min(2, math.min(width, height));
    var sumLum = 0.0;
    var count = 0;

    for (var y = 0; y < height; y++) {
      final isEdgeY = y < borderDepth || y >= height - borderDepth;
      final rowBase = y * width * 4;
      for (var x = 0; x < width; x++) {
        if (!isEdgeY && x >= borderDepth && x < width - borderDepth) {
          continue;
        }
        final idx = rowBase + x * 4;
        if (rgba[idx + 3] < 16) continue;
        final lum =
            (0.299 * rgba[idx] + 0.587 * rgba[idx + 1] + 0.114 * rgba[idx + 2]) /
                255.0;
        sumLum += lum;
        count++;
      }
    }

    if (count == 0) return 1.0;
    return sumLum / count;
  }

  static List<_CandidateBox> _mergeAdjacentBoxes(
    List<_CandidateBox> input, {
    required double gapThreshold,
  }) {
    final boxes = List<_CandidateBox>.of(input);
    var changed = true;
    while (changed) {
      changed = false;
      for (var i = 0; i < boxes.length; i++) {
        for (var j = i + 1; j < boxes.length; j++) {
          final a = boxes[i].rect;
          final b = boxes[j].rect;
          final expandedA = Rect.fromLTRB(
            a.left - gapThreshold,
            a.top - gapThreshold,
            a.right + gapThreshold,
            a.bottom + gapThreshold,
          );
          if (expandedA.overlaps(b)) {
            boxes[i] = _CandidateBox(
              rect: a.expandToInclude(b),
              isStrong: boxes[i].isStrong || boxes[j].isStrong,
              isChromatic: boxes[i].isChromatic || boxes[j].isChromatic,
            );
            boxes.removeAt(j);
            changed = true;
            break;
          }
        }
        if (changed) break;
      }
    }
    return boxes;
  }
}

class _CandidateBox {
  const _CandidateBox({
    required this.rect,
    required this.isStrong,
    required this.isChromatic,
  });

  final Rect rect;
  final bool isStrong;
  final bool isChromatic;
}

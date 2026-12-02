import 'dart:ui';

import 'text_line_index.dart';

/// Decision returned by [StrokeModeClassifier.classify].
enum StrokeMode {
  /// S Pen stroke starts on a text fragment → apply magnetic highlighting.
  magneticHighlight,

  /// S Pen stroke starts in white space / margin / figure → free-ink drawing.
  freeInk,
}

/// Classifies an S Pen `onPointerDown` contact point (in **PDF page coords**)
/// as either [StrokeMode.magneticHighlight] or [StrokeMode.freeInk].
///
/// ## Zoom-aware tolerance
/// At high zoom levels (e.g. 3x–4x), a fixed tolerance in PDF points feels too
/// large on screen and steals small margin/interlinear handwritten notes.
/// Passing `zoomScale` scales [hitTolerance] inversely down to [minZoomPdfTolerance]
/// so the physical capture radius remains ~6–8 logical screen pixels.
class StrokeModeClassifier {
  const StrokeModeClassifier({
    required this.lineIndex,
    this.hitTolerance = 8.0,
    this.minZoomPdfTolerance = 1.5,
    this.maxZoomPdfTolerance = 12.0,
  });

  /// Pre-built spatial index for the current page.
  final TextLineIndex lineIndex;

  /// Base tolerance in PDF points at 1.0x zoom.
  final double hitTolerance;

  /// Lower bound in PDF points at very high zoom.
  final double minZoomPdfTolerance;

  /// Upper bound in PDF points.
  final double maxZoomPdfTolerance;

  /// Effective PDF-point tolerance adjusted for [zoomScale].
  double effectiveToleranceForZoom(double zoomScale) {
    if (hitTolerance <= 0) return 0.0;
    final safeZoom = zoomScale <= 0 ? 1.0 : zoomScale;
    final scaled = hitTolerance / safeZoom;
    if (safeZoom <= 1.0) {
      return scaled.clamp(hitTolerance, maxZoomPdfTolerance);
    }
    return scaled.clamp(minZoomPdfTolerance, maxZoomPdfTolerance);
  }

  /// Returns [StrokeMode.magneticHighlight] if [point] overlaps any indexed
  /// text fragment (within zoom-adjusted tolerance); otherwise [StrokeMode.freeInk].
  StrokeMode classify(TextPoint point, {double zoomScale = 1.0}) {
    final tol = effectiveToleranceForZoom(zoomScale);
    final hits = lineIndex.hitTest(point, tolerance: tol);
    return hits.isNotEmpty ? StrokeMode.magneticHighlight : StrokeMode.freeInk;
  }

  // ── Coordinate conversion helpers (screen-normalized ↔ PDF points) ─────

  /// Maps normalized UI page coordinates `[0,1]×[0,1]` (Y-down) to PDF coords (Y-up).
  static TextPoint normalizedToPdf(Offset norm, Size pdfPageSize) {
    return TextPoint(
      norm.dx * pdfPageSize.width,
      (1.0 - norm.dy) * pdfPageSize.height,
    );
  }

  /// Maps PDF coords (Y-up) back to normalized UI page coordinates `[0,1]×[0,1]` (Y-down).
  static Offset pdfToNormalized(TextPoint point, Size pdfPageSize) {
    if (pdfPageSize.width <= 0 || pdfPageSize.height <= 0) {
      return Offset.zero;
    }
    return Offset(
      (point.x / pdfPageSize.width).clamp(0.0, 1.0),
      (1.0 - point.y / pdfPageSize.height).clamp(0.0, 1.0),
    );
  }

  // ── Palm-rejection & S Pen hardware button helpers ─────────────────────

  /// Returns `true` when the pointer kind string represents a touch
  /// (finger/palm) contact that should be rejected in stylus-only mode.
  static bool isPalmInput(String kindName) => kindName == 'touch';

  /// Returns `true` for stylus or inverted-stylus (eraser tip) pointer kinds.
  static bool isStylusDevice(String kindName) =>
      kindName == 'stylus' || kindName == 'invertedStylus';

  /// Returns `true` when the S Pen primary side button (`kPrimaryStylusButton` == `0x02`)
  /// is held (including while the tip is touching the screen, i.e. `buttons == 0x03`),
  /// or when an inverted eraser stylus tip is active.
  static bool isSideStylusButton(int buttons, {String? kindName}) =>
      (buttons & 0x02) != 0 || kindName == 'invertedStylus';
}

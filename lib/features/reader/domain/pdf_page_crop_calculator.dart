import 'dart:math' as math;
import 'dart:ui';

import '../../annotations/domain/text_line_index.dart';

/// Portion of a PDF page rendered inside a reader slot.
enum ScannedHalf { full, left, right }

/// Represents one logical page slot displayed in the reader viewport.
/// When [splitDoubleScannedPages] is enabled, each PDF page expands into two
/// slots (`left`, `right`) so scanned two-page spreads read as single pages.
class PdfVirtualPageSlot {
  const PdfVirtualPageSlot({
    required this.pageNumber,
    this.half = ScannedHalf.full,
  });

  final int pageNumber;
  final ScannedHalf half;

  String get displayLabel {
    return switch (half) {
      ScannedHalf.full => 'p. $pageNumber',
      ScannedHalf.left => 'p. $pageNumber (Esq.)',
      ScannedHalf.right => 'p. $pageNumber (Dir.)',
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PdfVirtualPageSlot &&
        other.pageNumber == pageNumber &&
        other.half == half;
  }

  @override
  int get hashCode => Object.hash(pageNumber, half);
}

/// Visual framing preferences for white-margin trimming and double-scan splitting.
class CropConfig {
  const CropConfig({
    this.autoCropMargins = false,
    this.paddingRatio = 0.025,
    this.splitDoubleScannedPages = false,
  });

  final bool autoCropMargins;
  final double paddingRatio;
  final bool splitDoubleScannedPages;

  CropConfig copyWith({
    bool? autoCropMargins,
    double? paddingRatio,
    bool? splitDoubleScannedPages,
  }) {
    return CropConfig(
      autoCropMargins: autoCropMargins ?? this.autoCropMargins,
      paddingRatio: (paddingRatio ?? this.paddingRatio).clamp(0.0, 0.12),
      splitDoubleScannedPages:
          splitDoubleScannedPages ?? this.splitDoubleScannedPages,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CropConfig &&
        other.autoCropMargins == autoCropMargins &&
        other.paddingRatio == paddingRatio &&
        other.splitDoubleScannedPages == splitDoubleScannedPages;
  }

  @override
  int get hashCode =>
      Object.hash(autoCropMargins, paddingRatio, splitDoubleScannedPages);
}

/// Pure geometry math for auto-trimming white margins, splitting double-page
/// scans, and preserving exact `[0..1] × [0..1]` annotation coordinates.
class PdfPageCropCalculator {
  const PdfPageCropCalculator._();

  /// Base normalized sub-rectangle `[0..1] × [0..1]` (Y-down) for [half].
  static Rect halfBounds(ScannedHalf half) {
    return switch (half) {
      ScannedHalf.full => const Rect.fromLTRB(0.0, 0.0, 1.0, 1.0),
      ScannedHalf.left => const Rect.fromLTRB(0.0, 0.0, 0.5, 1.0),
      ScannedHalf.right => const Rect.fromLTRB(0.5, 0.0, 1.0, 1.0),
    };
  }

  /// Computes the normalized visible sub-rect `[0..1] × [0..1]` (Y-down) of a
  /// PDF page given [half] and optional [autoCropMargins].
  ///
  /// When the detected text union would cover less than [minVisibleFraction] of
  /// [halfBounds(half)] (e.g., cover pages or mostly blank figures), falls back to
  /// [halfBounds(half)] to prevent over-cropping.
  static Rect computeVisibleRect({
    required ScannedHalf half,
    required bool autoCropMargins,
    required TextLineIndex? lineIndex,
    required double pageWidthPt,
    required double pageHeightPt,
    double paddingRatio = 0.025,
    double minVisibleFraction = 0.35,
  }) {
    final base = halfBounds(half);
    if (!autoCropMargins ||
        lineIndex == null ||
        lineIndex.lines.isEmpty ||
        pageWidthPt <= 0 ||
        pageHeightPt <= 0) {
      return base;
    }

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;
    var matchedCount = 0;

    for (final line in lineIndex.lines) {
      final b = line.lineBounds;
      if (b.isEmpty) continue;

      final normLeft = (b.left / pageWidthPt).clamp(0.0, 1.0);
      final normRight = (b.right / pageWidthPt).clamp(0.0, 1.0);
      final normTop = (1.0 - (b.top / pageHeightPt)).clamp(0.0, 1.0);
      final normBottom = (1.0 - (b.bottom / pageHeightPt)).clamp(0.0, 1.0);

      if (normRight <= normLeft || normBottom <= normTop) continue;
      final centerX = (normLeft + normRight) * 0.5;
      if (centerX < base.left || centerX > base.right) continue;

      matchedCount++;
      minX = math.min(minX, normLeft);
      maxX = math.max(maxX, normRight);
      minY = math.min(minY, normTop);
      maxY = math.max(maxY, normBottom);
    }

    if (matchedCount == 0 || !minX.isFinite || !minY.isFinite) {
      return base;
    }

    final pad = paddingRatio.clamp(0.0, 0.12);
    final cropped = Rect.fromLTRB(
      (minX - pad).clamp(base.left, base.right),
      (minY - pad).clamp(base.top, base.bottom),
      (maxX + pad).clamp(base.left, base.right),
      (maxY + pad).clamp(base.top, base.bottom),
    );

    if (cropped.width < base.width * minVisibleFraction ||
        cropped.height < base.height * minVisibleFraction) {
      return base;
    }
    return cropped;
  }

  /// Expands [totalPages] into sequential logical page slots.
  static List<PdfVirtualPageSlot> buildVirtualSlots({
    required int totalPages,
    required bool splitDoubleScannedPages,
  }) {
    if (totalPages <= 0) return const [];
    if (!splitDoubleScannedPages) {
      return [
        for (var p = 1; p <= totalPages; p++) PdfVirtualPageSlot(pageNumber: p),
      ];
    }
    return [
      for (var p = 1; p <= totalPages; p++) ...[
        PdfVirtualPageSlot(pageNumber: p, half: ScannedHalf.left),
        PdfVirtualPageSlot(pageNumber: p, half: ScannedHalf.right),
      ],
    ];
  }

  /// Total PageView items accounting for single/double spreads and split scans.
  /// Enabling [splitDoubleScannedPages] forces single-column mode.
  static int spreadCount({
    required int totalPages,
    required bool isDoublePage,
    required bool splitDoubleScannedPages,
  }) {
    if (totalPages <= 0) return 0;
    if (splitDoubleScannedPages) return totalPages * 2;
    if (!isDoublePage) return totalPages;
    return (totalPages + 1) ~/ 2;
  }

  /// Returns visible [PdfVirtualPageSlot]s for [spreadIndex].
  static List<PdfVirtualPageSlot> slotsForSpread({
    required int spreadIndex,
    required int totalPages,
    required bool isDoublePage,
    required bool splitDoubleScannedPages,
  }) {
    if (totalPages <= 0 || spreadIndex < 0) return const [];
    if (splitDoubleScannedPages) {
      final page = (spreadIndex ~/ 2) + 1;
      if (page > totalPages) return const [];
      final half = spreadIndex.isEven ? ScannedHalf.left : ScannedHalf.right;
      return [PdfVirtualPageSlot(pageNumber: page, half: half)];
    }
    if (!isDoublePage) {
      final page = spreadIndex + 1;
      return page <= totalPages
          ? [PdfVirtualPageSlot(pageNumber: page)]
          : const [];
    }

    final firstPage = spreadIndex * 2 + 1;
    if (firstPage > totalPages) return const [];
    final secondPage = firstPage + 1;
    if (secondPage <= totalPages) {
      return [
        PdfVirtualPageSlot(pageNumber: firstPage),
        PdfVirtualPageSlot(pageNumber: secondPage),
      ];
    }
    return [PdfVirtualPageSlot(pageNumber: firstPage)];
  }

  /// Maps a 1-based [pageNumber] (and optional scanned [half]) to its spread index.
  static int spreadIndexForPage({
    required int pageNumber,
    required int totalPages,
    required bool isDoublePage,
    required bool splitDoubleScannedPages,
    ScannedHalf half = ScannedHalf.full,
  }) {
    if (totalPages <= 0) return 0;
    final clamped = pageNumber.clamp(1, totalPages);
    if (splitDoubleScannedPages) {
      final base = (clamped - 1) * 2;
      return half == ScannedHalf.right ? base + 1 : base;
    }
    if (!isDoublePage) return clamped - 1;
    return (clamped - 1) ~/ 2;
  }

  /// Converts a viewport-relative normalized point `[0..1] × [0..1]` inside a
  /// cropped/split view back into full-page normalized `[0..1] × [0..1]` space.
  static Offset viewportToPageNormalized(Offset viewportNorm, Rect visibleRect) {
    final x = visibleRect.left + viewportNorm.dx.clamp(0.0, 1.0) * visibleRect.width;
    final y = visibleRect.top + viewportNorm.dy.clamp(0.0, 1.0) * visibleRect.height;
    return Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
  }

  /// Projects a full-page normalized `[0..1] × [0..1]` coordinate into the visible
  /// cropped/split viewport normalized coordinate space.
  static Offset pageToViewportNormalized(Offset pageNorm, Rect visibleRect) {
    final w = visibleRect.width <= 0 ? 1.0 : visibleRect.width;
    final h = visibleRect.height <= 0 ? 1.0 : visibleRect.height;
    return Offset(
      (pageNorm.dx - visibleRect.left) / w,
      (pageNorm.dy - visibleRect.top) / h,
    );
  }

  static bool isPointVisible(Offset pageNorm, Rect visibleRect) {
    return pageNorm.dx >= visibleRect.left &&
        pageNorm.dx <= visibleRect.right &&
        pageNorm.dy >= visibleRect.top &&
        pageNorm.dy <= visibleRect.bottom;
  }
}

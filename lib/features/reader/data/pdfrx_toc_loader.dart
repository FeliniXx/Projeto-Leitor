import 'dart:math' as math;

import 'package:pdfrx/pdfrx.dart';

import '../../annotations/data/pdfrx_text_line_adapter.dart';
import '../domain/chapter_progress_calculator.dart';
import '../domain/pdf_toc_extractor.dart';
import '../domain/toc_cache_store.dart';

/// Thin `pdfrx` adapter running cascade TOC extraction (`embedded` ->
/// `printedToc` -> `textHierarchy`) with bounded page scanning and JSON caching.
class PdfrxTocLoader {
  const PdfrxTocLoader._();

  static const int _maxHierarchySamplePages = 160;

  static Future<ExtractedTocResult> load({
    required PdfDocument document,
    required String fileHash,
    TocCacheStore? cacheStore,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && cacheStore != null) {
      final cached = await cacheStore.load(fileHash);
      if (cached != null) return cached;
    }

    final totalPages = document.pages.length;
    if (totalPages == 0) {
      return const ExtractedTocResult();
    }

    List<ChapterOutlineEntry> embedded = const [];
    try {
      final nodes = await document.loadOutline();
      embedded = _flattenOutline(nodes, 0);
    } catch (_) {
      embedded = const [];
    }

    if (embedded.isNotEmpty) {
      final result = PdfTocExtractor.extract(
        totalPages: totalPages,
        embeddedOutline: embedded,
        lines: const [],
      );
      if (cacheStore != null) {
        await cacheStore.save(fileHash, result);
      }
      return result;
    }

    final pageIndicesToScan = _selectPageIndicesToScan(totalPages);
    final collectedLines = <TocPageLine>[];

    for (final pageIndex in pageIndicesToScan) {
      final page = document.pages[pageIndex];
      try {
        final pageText = await page.loadStructuredText(ensureLoaded: true);
        final lineIndex = PdfrxTextLineAdapter.buildIndex(pageText);
        if (lineIndex.lines.isEmpty || page.width <= 0 || page.height <= 0) {
          continue;
        }
        for (final hit in lineIndex.lines) {
          final text = hit.text.trim();
          if (text.isEmpty) continue;
          final norm = hit.lineBounds.toNormalized(page.width, page.height);

          final fragHeights = hit.fragments
              .where((f) => f.text.trim().isNotEmpty && f.bounds.height > 0)
              .map((f) => f.bounds.height)
              .toList(growable: false);
          final fontSize = fragHeights.isNotEmpty
              ? _median(fragHeights)
              : hit.lineBounds.height;

          collectedLines.add(
            TocPageLine(
              pageNumber: page.pageNumber,
              text: text,
              fontSize: fontSize,
              topNorm: norm.top,
              bottomNorm: norm.bottom,
              leftNorm: norm.left,
            ),
          );
        }
      } catch (_) {
        // Ignore individual pages that lack readable structured text.
      }
    }

    final result = PdfTocExtractor.extract(
      totalPages: totalPages,
      embeddedOutline: const [],
      lines: collectedLines,
    );
    if (cacheStore != null) {
      await cacheStore.save(fileHash, result);
    }
    return result;
  }

  static List<int> _selectPageIndicesToScan(int totalPages) {
    final indices = <int>[];
    final frontEnd = math.min(20, totalPages);
    for (var i = 0; i < frontEnd; i++) {
      indices.add(i);
    }
    if (totalPages <= frontEnd) return indices;

    final remainingCount = totalPages - frontEnd;
    final budget = math.max(1, _maxHierarchySamplePages - frontEnd);
    final stride = remainingCount <= budget ? 1 : (remainingCount / budget).ceil();
    for (var i = frontEnd; i < totalPages; i += stride) {
      indices.add(i);
    }
    return indices;
  }

  static List<ChapterOutlineEntry> _flattenOutline(
    List<PdfOutlineNode> nodes,
    int depth,
  ) {
    final result = <ChapterOutlineEntry>[];
    for (final node in nodes) {
      final page = node.dest?.pageNumber;
      if (page != null && page >= 1 && node.title.trim().isNotEmpty) {
        result.add(
          ChapterOutlineEntry(
            title: node.title.trim(),
            startPage: page,
            depth: depth,
          ),
        );
      }
      if (node.children.isNotEmpty) {
        result.addAll(_flattenOutline(node.children, depth + 1));
      }
    }
    return result;
  }

  static double _median(List<double> values) {
    final sorted = List<double>.of(values)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) * 0.5;
  }
}

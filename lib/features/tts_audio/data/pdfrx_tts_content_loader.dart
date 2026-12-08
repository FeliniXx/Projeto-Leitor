import 'dart:ui';

import 'package:pdfrx/pdfrx.dart';

import '../../annotations/domain/text_line_index.dart';
import '../domain/tts_page_content.dart';
import '../domain/tts_segmenter.dart';

/// Builds [TtsPageContent] from pdfrx page text, mapping each narrated segment
/// to per-line highlight rectangles.
class PdfrxTtsContentLoader {
  const PdfrxTtsContentLoader(this.document);

  final PdfDocument document;

  Future<TtsPageContent?> load(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > document.pages.length) return null;
    final page = document.pages[pageNumber - 1];
    final pageText = await page.loadStructuredText(ensureLoaded: true);
    final segments = const TtsSegmenter().split(pageText.fullText);

    return TtsPageContent(
      pageNumber: pageNumber,
      segments: segments,
      highlightRectsFor: (segment) {
        if (pageText.fragments.isEmpty ||
            segment.start < 0 ||
            segment.end <= segment.start ||
            segment.end > pageText.fullText.length) {
          return const <Rect>[];
        }
        try {
          final range = PdfPageTextRange(
            pageText: pageText,
            start: segment.start,
            end: segment.end,
          );
          if (range.firstFragmentIndex < 0 ||
              range.lastFragmentIndex < range.firstFragmentIndex) {
            return const <Rect>[];
          }
          final raw = range
              .enumerateFragmentBoundingRects()
              .map((fb) => fb.bounds)
              .map((r) => TextRect(r.left, r.top, r.right, r.bottom))
              .toList();
          return mergeRectsIntoLines(raw)
              .map((r) => r.toNormalized(page.width, page.height))
              .toList(growable: false);
        } catch (_) {
          return const <Rect>[];
        }
      },
    );
  }
}

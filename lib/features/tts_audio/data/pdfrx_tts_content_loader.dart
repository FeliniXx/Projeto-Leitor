import 'dart:ui';

import 'package:pdfrx/pdfrx.dart';

import '../../ai_indexing/data/pdfrx_page_text_extractor.dart';
import '../../ai_indexing/domain/ocr_text_recognizer.dart';
import '../../annotations/domain/text_line_index.dart';
import '../domain/tts_page_content.dart';
import '../domain/tts_segmenter.dart';

/// Builds [TtsPageContent] from pdfrx page text (with offline OCR fallback
/// for scanned pages), mapping each narrated segment to per-line highlight rects.
class PdfrxTtsContentLoader {
  const PdfrxTtsContentLoader(this.document, {this.ocrRecognizer});

  final PdfDocument document;
  final OcrTextRecognizer? ocrRecognizer;

  Future<TtsPageContent?> load(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > document.pages.length) return null;
    final page = document.pages[pageNumber - 1];
    final pageText = await page.loadStructuredText(ensureLoaded: true);

    if (pageText.fullText.trim().isEmpty && ocrRecognizer != null) {
      return _loadFromOcr(pageNumber, page);
    }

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

  Future<TtsPageContent> _loadFromOcr(int pageNumber, PdfPage page) async {
    try {
      final pngBytes = await renderPdfPagePngForOcr(page);
      if (pngBytes == null || pngBytes.isEmpty) {
        return TtsPageContent(
          pageNumber: pageNumber,
          segments: const [],
          highlightRectsFor: (_) => const <Rect>[],
        );
      }
      final ocrResult = await ocrRecognizer!.recognizePngBytes(pngBytes);
      if (ocrResult.isEmpty) {
        return TtsPageContent(
          pageNumber: pageNumber,
          segments: const [],
          highlightRectsFor: (_) => const <Rect>[],
        );
      }

      final buffer = StringBuffer();
      final lineSpans = <({int start, int end, Rect rect})>[];
      for (final line in ocrResult.lines) {
        final trimmed = line.text.trim();
        if (trimmed.isEmpty) continue;
        if (buffer.isNotEmpty) buffer.write('\n');
        final start = buffer.length;
        buffer.write(trimmed);
        final end = buffer.length;
        lineSpans.add((
          start: start,
          end: end,
          rect: Rect.fromLTRB(line.left, line.top, line.right, line.bottom),
        ));
      }

      final fullText = buffer.toString();
      final segments = const TtsSegmenter().split(fullText);

      return TtsPageContent(
        pageNumber: pageNumber,
        segments: segments,
        highlightRectsFor: (segment) {
          if (lineSpans.isEmpty || segment.end <= segment.start) {
            return const <Rect>[];
          }
          return lineSpans
              .where(
                (span) => span.end > segment.start && span.start < segment.end,
              )
              .map((span) => span.rect)
              .toList(growable: false);
        },
      );
    } catch (_) {
      return TtsPageContent(
        pageNumber: pageNumber,
        segments: const [],
        highlightRectsFor: (_) => const <Rect>[],
      );
    }
  }
}

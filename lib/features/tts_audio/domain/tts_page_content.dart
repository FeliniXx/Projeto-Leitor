import 'dart:ui';

import 'tts_segmenter.dart';

/// Narratable content of one PDF page plus a resolver that maps each segment to
/// highlight rectangles (normalized `[0,1]×[0,1]`, Y-down, per text line).
class TtsPageContent {
  const TtsPageContent({
    required this.pageNumber,
    required this.segments,
    required this.highlightRectsFor,
  });

  final int pageNumber;
  final List<TtsSegment> segments;
  final List<Rect> Function(TtsSegment segment) highlightRectsFor;
}

/// Loads [TtsPageContent] for a 1-based page number (`null` when unavailable).
typedef TtsPageContentLoader = Future<TtsPageContent?> Function(int pageNumber);

/// Currently highlighted passage, painted over the PDF page being narrated.
/// Scoped optionally to [bookId] so multi-document split screens never cross-highlight.
class TtsHighlight {
  const TtsHighlight({
    required this.pageNumber,
    required this.rects,
    this.bookId,
  });

  final int pageNumber;
  final List<Rect> rects;
  final String? bookId;
}

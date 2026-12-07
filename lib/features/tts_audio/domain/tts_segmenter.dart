import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../annotations/domain/text_line_index.dart';

/// One narratable unit (sentence or short paragraph) with offsets into the
/// page's `fullText`, so the reader can highlight exactly what is being spoken.
class TtsSegment {
  const TtsSegment({
    required this.index,
    required this.start,
    required this.end,
    required this.text,
  });

  final int index;

  /// Inclusive start offset in the original page text.
  final int start;

  /// Exclusive end offset in the original page text.
  final int end;

  /// Whitespace-normalized text sent to the TTS engine / voice API.
  final String text;
}

/// Splits page text into sentence-level segments.
///
/// - Hard paragraph breaks (blank lines) always close a segment.
/// - Very short sentences (< [minChars]) are merged with the following one so
///   abbreviations like "Sr." or "p. 12" don't become one-word utterances.
/// - Sentences longer than [maxChars] are cut at the last whitespace.
class TtsSegmenter {
  const TtsSegmenter({this.maxChars = 420, this.minChars = 40});

  final int maxChars;
  final int minChars;

  static final RegExp _paragraphBreak = RegExp(r'\r?\n[ \t]*\r?\n');
  static final RegExp _sentence = RegExp(
    r'[^.!?…]+(?:[.!?…]+["”’)\]]*|$)',
    dotAll: true,
  );
  static final RegExp _abbreviationEnding = RegExp(
    r'(?:^|\s)(?:dr|dra|sr|sra|prof|profa|fig|cap|art|vol|ed|obs|ex|etc|vs|pp|p|n|nr|tel|ref|e\.g|i\.e)\.$',
    caseSensitive: false,
  );
  static final RegExp _decimalTail = RegExp(r'\d\.$');
  static final RegExp _digitLead = RegExp(r'^\s*\d');

  List<TtsSegment> split(String fullText) {
    final ranges = <(int, int)>[];

    var cursor = 0;
    for (final m in _paragraphBreak.allMatches(fullText)) {
      _splitParagraph(fullText, cursor, m.start, ranges);
      cursor = m.end;
    }
    _splitParagraph(fullText, cursor, fullText.length, ranges);

    final segments = <TtsSegment>[];
    for (final (start, end) in ranges) {
      final normalized =
          fullText.substring(start, end).replaceAll(RegExp(r'\s+'), ' ').trim();
      if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(normalized)) {
        continue;
      }
      segments.add(
        TtsSegment(
          index: segments.length,
          start: start,
          end: end,
          text: normalized,
        ),
      );
    }
    return segments;
  }

  void _splitParagraph(
    String full,
    int start,
    int end,
    List<(int, int)> out,
  ) {
    if (end <= start) return;
    final paragraph = full.substring(start, end);

    int? curStart;
    int? curEnd;

    void flush() {
      if (curStart != null && curEnd != null) {
        _emitBounded(full, curStart!, curEnd!, out);
      }
      curStart = null;
      curEnd = null;
    }

    for (final m in _sentence.allMatches(paragraph)) {
      final sStart = start + m.start;
      final sEnd = start + m.end;
      if (full.substring(sStart, sEnd).trim().isEmpty) continue;

      if (curStart == null) {
        curStart = sStart;
        curEnd = sEnd;
      } else {
        final curTrimmed = full.substring(curStart!, curEnd!).trim();
        final curLen = curTrimmed.length;
        final nextSlice = full.substring(sStart, sEnd);
        final isAbbreviation = _abbreviationEnding.hasMatch(curTrimmed);
        final isDecimalBreak =
            _decimalTail.hasMatch(curTrimmed) && _digitLead.hasMatch(nextSlice);

        if (curLen < minChars || isAbbreviation || isDecimalBreak) {
          curEnd = sEnd;
        } else {
          flush();
          curStart = sStart;
          curEnd = sEnd;
        }
      }
    }
    flush();
  }

  void _emitBounded(String full, int start, int end, List<(int, int)> out) {
    // Trim leading/trailing whitespace while keeping offsets aligned.
    while (start < end && full[start].trim().isEmpty) {
      start++;
    }
    while (end > start && full[end - 1].trim().isEmpty) {
      end--;
    }
    if (end <= start) return;

    while (end - start > maxChars) {
      var cut = start + maxChars;
      final window = full.substring(start, cut);
      final lastSpace = window.lastIndexOf(RegExp(r'\s'));
      if (lastSpace > maxChars ~/ 2) cut = start + lastSpace;
      out.add((start, cut));
      start = cut;
      while (start < end && full[start].trim().isEmpty) {
        start++;
      }
    }
    if (end > start) out.add((start, end));
  }
}

/// Deterministic cache identity for a narrated segment.
///
/// `sha256(normalizedText | voiceProfileId | speed)` — the same sentence read
/// with the same voice and speed is billed to the voice API exactly once.
class TtsCacheKey {
  const TtsCacheKey._();

  static String compute({
    required String text,
    required String voiceProfileId,
    required double speed,
    String? language,
  }) {
    final normalized = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final langPart = (language != null && language.trim().isNotEmpty)
        ? '|${language.trim()}'
        : '';
    final payload =
        '$normalized|$voiceProfileId|${speed.toStringAsFixed(2)}$langPart';
    return sha256.convert(utf8.encode(payload)).toString();
  }
}

/// Merges per-fragment rectangles (PDF space, Y-up) that sit on the same text
/// line so the reader paints one clean highlight bar per line.
List<TextRect> mergeRectsIntoLines(List<TextRect> rects) {
  final valid = rects.where((r) => r.isNotEmpty).toList()
    ..sort((a, b) {
      final dy = b.centerY.compareTo(a.centerY);
      if ((a.centerY - b.centerY).abs() > 0.5 * a.height) return dy;
      return a.left.compareTo(b.left);
    });

  final lines = <TextRect>[];
  for (final r in valid) {
    var merged = false;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final sameLine =
          (line.centerY - r.centerY).abs() <= 0.6 * (line.height < r.height ? line.height : r.height);
      if (sameLine) {
        lines[i] = line.merge(r);
        merged = true;
        break;
      }
    }
    if (!merged) lines.add(r);
  }
  return lines;
}

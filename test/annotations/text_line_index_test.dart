import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../../lib/features/annotations/domain/text_line_index.dart';

TextFragmentBox _frag(
  String text, {
  required double left,
  required double bottom,
  required double right,
  required double top,
  List<TextRect> charRects = const [],
}) {
  return TextFragmentBox(
    text: text,
    bounds: TextRect(left, top, right, bottom),
    charRects: charRects,
  );
}

void main() {
  group('TextLineIndex – basic hit-test', () {
    late TextLineIndex idx;

    setUp(() {
      idx = TextLineIndex(fragments: [
        _frag('Hello', left: 10, bottom: 20, right: 100, top: 30),
      ]);
    });

    test('point inside bounds → 1 hit', () {
      final hits = idx.hitTest(const TextPoint(55, 25));
      expect(hits, hasLength(1));
      expect(hits.first.fragments.first.text, 'Hello');
    });

    test('point above bounds → 0 hits', () {
      expect(idx.hitTest(const TextPoint(55, 50)), isEmpty);
    });

    test('point below bounds → 0 hits', () {
      expect(idx.hitTest(const TextPoint(55, 5)), isEmpty);
    });

    test('point to the left → 0 hits', () {
      expect(idx.hitTest(const TextPoint(5, 25)), isEmpty);
    });

    test('point to the right → 0 hits', () {
      expect(idx.hitTest(const TextPoint(120, 25)), isEmpty);
    });

    test('point exactly on border with default tolerance → hits', () {
      expect(idx.hitTest(const TextPoint(10, 25)), hasLength(1));
    });
  });

  group('TextLineIndex – tolerance', () {
    late TextLineIndex idx;

    setUp(() {
      idx = TextLineIndex(fragments: [
        _frag('Word', left: 50, bottom: 50, right: 150, top: 60),
      ]);
    });

    test('point just outside with tolerance=0 → miss', () {
      expect(idx.hitTest(const TextPoint(44, 55), tolerance: 0), isEmpty);
    });

    test('point 5pt outside with tolerance=8 → hit', () {
      expect(idx.hitTest(const TextPoint(44, 55), tolerance: 8), hasLength(1));
    });
  });

  group('TextLineIndex – two separate lines', () {
    late TextLineIndex idx;

    setUp(() {
      idx = TextLineIndex(fragments: [
        _frag('Line1', left: 10, bottom: 100, right: 200, top: 112),
        _frag('Line2', left: 10, bottom: 80, right: 200, top: 92),
      ]);
    });

    test('point on Line1 → returns Line1', () {
      final hits = idx.hitTest(const TextPoint(100, 106));
      expect(hits, hasLength(1));
      expect(hits.first.fragments.first.text, 'Line1');
    });

    test('point on Line2 → returns Line2', () {
      final hits = idx.hitTest(const TextPoint(100, 86));
      expect(hits, hasLength(1));
      expect(hits.first.fragments.first.text, 'Line2');
    });

    test('point in gap between lines → 0 hits', () {
      expect(idx.hitTest(const TextPoint(100, 96), tolerance: 0), isEmpty);
    });
  });

  group('TextLineIndex – two-column layout isolation', () {
    late TextLineIndex idx;

    setUp(() {
      idx = TextLineIndex(fragments: [
        _frag('LeftRow1', left: 20, bottom: 200, right: 240, top: 212),
        _frag('RightRow1', left: 310, bottom: 200, right: 540, top: 212),
        _frag('LeftRow2', left: 20, bottom: 180, right: 240, top: 192),
        _frag('RightRow2', left: 310, bottom: 180, right: 540, top: 192),
      ]);
    });

    test('separates left and right columns into distinct column-line hits', () {
      expect(idx.lines, hasLength(4));
      final leftLines = idx.lines.where((l) => l.columnIndex == 0).toList();
      final rightLines = idx.lines.where((l) => l.columnIndex == 1).toList();
      expect(leftLines, hasLength(2));
      expect(rightLines, hasLength(2));
      expect(leftLines.first.lineBounds.right, lessThanOrEqualTo(240));
      expect(rightLines.first.lineBounds.left, greaterThanOrEqualTo(310));
    });

    test('point in left column → hits LeftRow1 only', () {
      final hits = idx.hitTest(const TextPoint(130, 206), tolerance: 0);
      expect(hits, hasLength(1));
      expect(hits.first.text, 'LeftRow1');
    });

    test('point in right column → hits RightRow1 only', () {
      final hits = idx.hitTest(const TextPoint(420, 206), tolerance: 0);
      expect(hits, hasLength(1));
      expect(hits.first.text, 'RightRow1');
    });

    test('point in column gutter → miss with tolerance=0', () {
      expect(idx.hitTest(const TextPoint(275, 206), tolerance: 0), isEmpty);
    });

    test('vertical magnetic snap in left column never crosses into right column', () {
      final snapped = idx.snapHighlight(
        const [
          TextPoint(60, 206),
          TextPoint(120, 196),
          TextPoint(180, 186),
        ],
        tolerance: 4,
      );
      expect(snapped, isNotNull);
      expect(snapped!.rects, hasLength(2));
      expect(snapped.extractedText, 'LeftRow1 LeftRow2');
      for (final rect in snapped.rects) {
        expect(rect.right, lessThanOrEqualTo(240));
      }
    });
  });

  group('TextLineIndex – skewed / tilted OCR lines', () {
    test('chains multi-word tilted line (~4 deg slope) without splitting or merging next line', () {
      // Top line slopes down from y=300 to y=276 across x=[20..420]
      // Second stacked line slopes down from y=278 to y=254 across x=[20..420]
      final frags = <TextFragmentBox>[
        _frag('T1', left: 20, bottom: 294, right: 90, top: 306),
        _frag('T2', left: 100, bottom: 288, right: 170, top: 300),
        _frag('T3', left: 180, bottom: 282, right: 250, top: 294),
        _frag('T4', left: 260, bottom: 276, right: 330, top: 288),
        _frag('T5', left: 340, bottom: 270, right: 410, top: 282),
        // Stacked second tilted line 22pt below:
        _frag('B1', left: 20, bottom: 272, right: 90, top: 284),
        _frag('B2', left: 100, bottom: 266, right: 170, top: 278),
        _frag('B3', left: 180, bottom: 260, right: 250, top: 272),
        _frag('B4', left: 260, bottom: 254, right: 330, top: 266),
        _frag('B5', left: 340, bottom: 248, right: 410, top: 260),
      ];

      final idx = TextLineIndex(fragments: frags);
      expect(idx.lines, hasLength(2));
      expect(idx.lines[0].text, 'T1 T2 T3 T4 T5');
      expect(idx.lines[1].text, 'B1 B2 B3 B4 B5');
    });

    test('uses charRects on single skewed OCR fragment to avoid false hits in empty AABB corner', () {
      // Diagonal line from (20, 200) to (320, 170): AABB is [20, 165, 320, 205]
      final charRects = List.generate(10, (i) {
        final left = 20.0 + i * 30.0;
        final bottom = 195.0 - i * 3.0;
        return TextRect(left, bottom + 10.0, left + 25.0, bottom);
      });
      final idx = TextLineIndex(fragments: [
        _frag(
          'TiltedLine',
          left: 20,
          bottom: 168,
          right: 315,
          top: 205,
          charRects: charRects,
        ),
      ]);

      // Empty upper-right corner of the AABB is at (300, 200), far from char 9 [290..315, y=168..178]
      expect(idx.hitTest(const TextPoint(300, 200), tolerance: 4), isEmpty);
      // Point directly on char 9 (300, 173) hits!
      expect(idx.hitTest(const TextPoint(300, 173), tolerance: 4), hasLength(1));
    });
  });

  group('TextLineIndex – empty & margin & normalization', () {
    test('no crash on empty input', () {
      final idx = TextLineIndex(fragments: []);
      expect(idx.hitTest(const TextPoint(0, 0)), isEmpty);
      expect(idx.snapHighlight(const [TextPoint(0, 0)]), isNull);
    });

    test('point far from all bounds → empty result', () {
      final idx = TextLineIndex(fragments: [
        _frag('Text', left: 10, bottom: 50, right: 100, top: 62),
      ]);
      expect(idx.hitTest(const TextPoint(500, 500), tolerance: 0), isEmpty);
    });

    test('TextRect normalized conversion flips Y accurately', () {
      const pdfRect = TextRect(100, 600, 300, 500);
      final norm = pdfRect.toNormalized(500, 1000);
      expect(norm.left, closeTo(0.2, 1e-6));
      expect(norm.top, closeTo(0.4, 1e-6));
      expect(norm.right, closeTo(0.6, 1e-6));
      expect(norm.bottom, closeTo(0.5, 1e-6));

      final back = TextRect.fromNormalized(norm, 500, 1000);
      expect(back.left, closeTo(100, 1e-6));
      expect(back.top, closeTo(600, 1e-6));
      expect(back.right, closeTo(300, 1e-6));
      expect(back.bottom, closeTo(500, 1e-6));
    });
  });
}

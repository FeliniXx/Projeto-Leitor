import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:projeto_leitor/features/annotations/domain/stroke_mode_classifier.dart';
import 'package:projeto_leitor/features/annotations/domain/text_line_index.dart';

TextFragmentBox _frag(
  String text, {
  required double left,
  required double bottom,
  required double right,
  required double top,
}) {
  return TextFragmentBox(
    text: text,
    bounds: TextRect(left, top, right, bottom),
  );
}

void main() {
  group('StrokeModeClassifier – classification & zoom tolerance', () {
    late TextLineIndex lineIndex;

    setUp(() {
      lineIndex = TextLineIndex(fragments: [
        _frag('Hello World', left: 10, bottom: 50, right: 200, top: 65),
      ]);
    });

    test('point on text → magneticHighlight', () {
      final classifier = StrokeModeClassifier(lineIndex: lineIndex);
      expect(
        classifier.classify(const TextPoint(100, 57)),
        StrokeMode.magneticHighlight,
      );
    });

    test('point in margin → freeInk', () {
      final classifier = StrokeModeClassifier(lineIndex: lineIndex);
      expect(
        classifier.classify(const TextPoint(400, 57)),
        StrokeMode.freeInk,
      );
    });

    test('point exactly on boundary (default tolerance) → magneticHighlight', () {
      final classifier = StrokeModeClassifier(lineIndex: lineIndex);
      expect(
        classifier.classify(const TextPoint(10, 57)),
        StrokeMode.magneticHighlight,
      );
    });

    test('point just outside with zero tolerance → freeInk', () {
      final classifier =
          StrokeModeClassifier(lineIndex: lineIndex, hitTolerance: 0);
      expect(
        classifier.classify(const TextPoint(5, 57)),
        StrokeMode.freeInk,
      );
    });

    test('high zoom shrinks PDF tolerance so margin notes near text stay freeInk', () {
      final classifier =
          StrokeModeClassifier(lineIndex: lineIndex, hitTolerance: 8.0);
      // 5pt above text top (65 + 5 = 70):
      // At 1.0x zoom (tol=8.0pt) → magneticHighlight
      expect(
        classifier.classify(const TextPoint(100, 70), zoomScale: 1.0),
        StrokeMode.magneticHighlight,
      );
      // At 4.0x zoom (tol=8/4 = 2.0pt) → freeInk
      expect(
        classifier.classify(const TextPoint(100, 70), zoomScale: 4.0),
        StrokeMode.freeInk,
      );
    });

    test('empty page (no text) → always freeInk', () {
      final emptyIndex = TextLineIndex(fragments: []);
      final classifier = StrokeModeClassifier(lineIndex: emptyIndex);
      expect(
        classifier.classify(const TextPoint(100, 100)),
        StrokeMode.freeInk,
      );
    });

    test('point between lines → freeInk', () {
      final twoLineIndex = TextLineIndex(fragments: [
        _frag('Line1', left: 10, bottom: 100, right: 200, top: 112),
        _frag('Line2', left: 10, bottom: 80, right: 200, top: 92),
      ]);
      final classifier =
          StrokeModeClassifier(lineIndex: twoLineIndex, hitTolerance: 0);
      expect(
        classifier.classify(const TextPoint(100, 96)),
        StrokeMode.freeInk,
      );
    });
  });

  group('StrokeModeClassifier – coordinate roundtrips', () {
    test('normalizedToPdf and pdfToNormalized are inverses', () {
      const pageSize = Size(612, 792);
      const norm = Offset(0.25, 0.25); // 25% from left, 25% from top
      final pdfPt = StrokeModeClassifier.normalizedToPdf(norm, pageSize);
      expect(pdfPt.x, closeTo(153.0, 1e-6));
      expect(pdfPt.y, closeTo(594.0, 1e-6)); // 75% from bottom

      final roundtrip = StrokeModeClassifier.pdfToNormalized(pdfPt, pageSize);
      expect(roundtrip.dx, closeTo(norm.dx, 1e-6));
      expect(roundtrip.dy, closeTo(norm.dy, 1e-6));
    });
  });

  group('StrokeModeClassifier – palm rejection & side button', () {
    test('kind==stylus / invertedStylus → stylus device, not palm', () {
      expect(StrokeModeClassifier.isPalmInput('stylus'), isFalse);
      expect(StrokeModeClassifier.isStylusDevice('stylus'), isTrue);
      expect(StrokeModeClassifier.isStylusDevice('invertedStylus'), isTrue);
    });

    test('kind==touch → is palm, not stylus', () {
      expect(StrokeModeClassifier.isPalmInput('touch'), isTrue);
      expect(StrokeModeClassifier.isStylusDevice('touch'), isFalse);
    });

    test('side button detected both hovering (0x02) and touching screen (0x03)', () {
      expect(StrokeModeClassifier.isSideStylusButton(0x01), isFalse);
      expect(StrokeModeClassifier.isSideStylusButton(0x02), isTrue);
      expect(StrokeModeClassifier.isSideStylusButton(0x03), isTrue);
      expect(
        StrokeModeClassifier.isSideStylusButton(0x01, kindName: 'invertedStylus'),
        isTrue,
      );
    });
  });
}

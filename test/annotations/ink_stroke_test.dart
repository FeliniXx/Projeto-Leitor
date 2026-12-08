import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:projeto_leitor/features/annotations/domain/ink_stroke.dart';

void main() {
  group('InkStroke', () {
    test('serializes and deserializes geometry JSON cleanly', () {
      const stroke = InkStroke(
        colorHex: '#9B2C2C',
        baseWidth: 3.0,
        opacity: 0.9,
        points: [
          InkPoint(offset: Offset(0.1, 0.2), pressure: 0.3, timestamp: 100),
          InkPoint(offset: Offset(0.4, 0.5), pressure: 0.8, timestamp: 116),
        ],
      );

      final json = stroke.toGeometryJson();
      final decoded = InkStroke.fromGeometryJson(json);

      expect(decoded.colorHex, '#9B2C2C');
      expect(decoded.baseWidth, 3.0);
      expect(decoded.opacity, 0.9);
      expect(decoded.points, hasLength(2));
      expect(decoded.points.last.pressure, 0.8);
      expect(decoded.bounds, const Rect.fromLTRB(0.1, 0.2, 0.4, 0.5));
    });

    test('modulates width by S Pen pressure within [0.6, 12.0]', () {
      expect(InkStroke.widthForPressure(3.0, 0.0), closeTo(1.2, 1e-6));
      expect(InkStroke.widthForPressure(3.0, 1.0), closeTo(4.2, 1e-6));
      expect(InkStroke.widthForPressure(0.5, 0.0), 0.6);
      expect(InkStroke.widthForPressure(20.0, 1.0), 12.0);
    });

    test('builds non-empty smooth Bézier path scaled to page size', () {
      const stroke = InkStroke(
        colorHex: '#111111',
        baseWidth: 2.5,
        points: [
          InkPoint(offset: Offset(0.1, 0.1), pressure: 0.5, timestamp: 1),
          InkPoint(offset: Offset(0.5, 0.3), pressure: 0.7, timestamp: 2),
          InkPoint(offset: Offset(0.8, 0.2), pressure: 0.6, timestamp: 3),
        ],
      );
      final path = stroke.buildPath(const Size(600, 800));
      final bounds = path.getBounds();
      expect(bounds.left, closeTo(60, 1));
      expect(bounds.right, closeTo(480, 1));
    });
  });

  group('MagneticHighlightGeometry', () {
    test('roundtrips normalized highlight rects and extracted text', () {
      const highlight = MagneticHighlightGeometry(
        colorHex: '#FFE066',
        opacity: 0.38,
        extractedText: 'Arquitetura Limpa',
        normalizedRects: [
          Rect.fromLTRB(0.1, 0.2, 0.6, 0.23),
          Rect.fromLTRB(0.1, 0.24, 0.45, 0.27),
        ],
      );

      final decoded =
          MagneticHighlightGeometry.fromGeometryJson(highlight.toGeometryJson());
      expect(decoded.colorHex, '#FFE066');
      expect(decoded.extractedText, 'Arquitetura Limpa');
      expect(decoded.normalizedRects, hasLength(2));
      expect(decoded.bounds, const Rect.fromLTRB(0.1, 0.2, 0.6, 0.27));
    });
  });
}

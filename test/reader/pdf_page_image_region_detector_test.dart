import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/features/reader/domain/pdf_page_image_region_detector.dart';

Uint8List _solidRgba(
  int width,
  int height, {
  int r = 250,
  int g = 248,
  int b = 244,
  int a = 255,
}) {
  final bytes = Uint8List(width * height * 4);
  for (var i = 0; i < width * height; i++) {
    final idx = i * 4;
    bytes[idx] = r;
    bytes[idx + 1] = g;
    bytes[idx + 2] = b;
    bytes[idx + 3] = a;
  }
  return bytes;
}

void _paintRect(
  Uint8List rgba,
  int width,
  int height,
  Rect normRect, {
  required int r,
  required int g,
  required int b,
  bool gradient = false,
}) {
  final x0 = (normRect.left * width).round().clamp(0, width);
  final x1 = (normRect.right * width).round().clamp(0, width);
  final y0 = (normRect.top * height).round().clamp(0, height);
  final y1 = (normRect.bottom * height).round().clamp(0, height);

  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final idx = (y * width + x) * 4;
      if (gradient) {
        final t = ((x - x0) + (y - y0)) /
            ((x1 - x0 + y1 - y0).clamp(1, 10000));
        rgba[idx] = (70 + (t * 90)).round().clamp(0, 255);
        rgba[idx + 1] = (70 + (t * 90)).round().clamp(0, 255);
        rgba[idx + 2] = (70 + (t * 90)).round().clamp(0, 255);
      } else {
        rgba[idx] = r;
        rgba[idx + 1] = g;
        rgba[idx + 2] = b;
      }
      rgba[idx + 3] = 255;
    }
  }
}

void main() {
  group('PdfPageImageRegionDetector', () {
    test('returns empty imageRegions on plain B&W text pages', () {
      const w = 96;
      const h = 128;
      final bytes = _solidRgba(w, h, r: 252, g: 250, b: 245);

      // Paint thin dark horizontal text strips across the page (sparse text).
      for (var y = 20; y < 90; y += 6) {
        _paintRect(
          bytes,
          w,
          h,
          Rect.fromLTRB(0.15, y / h, 0.85, (y + 1) / h),
          r: 25,
          g: 25,
          b: 25,
        );
      }

      final analysis = PdfPageImageRegionDetector.detectFromRgba(
        rgbaBytes: bytes,
        width: w,
        height: h,
      );

      expect(analysis.isAlreadyDarkPage, isFalse);
      expect(analysis.imageRegions, isEmpty);
    });

    test('detects chromatic photo or chart bounding box while sparing text area',
        () {
      const w = 96;
      const h = 128;
      final bytes = _solidRgba(w, h, r: 252, g: 250, b: 245);

      const photoNorm = Rect.fromLTRB(0.20, 0.25, 0.78, 0.60);
      _paintRect(bytes, w, h, photoNorm, r: 42, g: 132, b: 205);

      // Paint B&W text line below the figure.
      _paintRect(
        bytes,
        w,
        h,
        const Rect.fromLTRB(0.15, 0.78, 0.85, 0.79),
        r: 20,
        g: 20,
        b: 20,
      );

      final analysis = PdfPageImageRegionDetector.detectFromRgba(
        rgbaBytes: bytes,
        width: w,
        height: h,
      );

      expect(analysis.isAlreadyDarkPage, isFalse);
      expect(analysis.imageRegions, hasLength(1));
      final detected = analysis.imageRegions.single;
      expect(detected.left, lessThanOrEqualTo(0.22));
      expect(detected.top, lessThanOrEqualTo(0.27));
      expect(detected.right, greaterThanOrEqualTo(0.76));
      expect(detected.bottom, greaterThanOrEqualTo(0.58));
      expect(detected.bottom, lessThan(0.76));
    });

    test('detects grayscale shaded photo regions with zero saturation', () {
      const w = 96;
      const h = 128;
      final bytes = _solidRgba(w, h, r: 255, g: 255, b: 255);

      const grayPhoto = Rect.fromLTRB(0.25, 0.30, 0.75, 0.65);
      _paintRect(
        bytes,
        w,
        h,
        grayPhoto,
        r: 110,
        g: 110,
        b: 110,
        gradient: true,
      );

      final analysis = PdfPageImageRegionDetector.detectFromRgba(
        rgbaBytes: bytes,
        width: w,
        height: h,
      );

      expect(analysis.isAlreadyDarkPage, isFalse);
      expect(analysis.imageRegions, isNotEmpty);
      expect(
        analysis.imageRegions.any(
          (r) => r.overlaps(const Rect.fromLTRB(0.30, 0.35, 0.70, 0.60)),
        ),
        isTrue,
      );
    });

    test('detects B&W diagrams outside text line rects while preserving text',
        () {
      const w = 96;
      const h = 128;
      final bytes = _solidRgba(w, h, r: 255, g: 255, b: 255);

      // Text lines at top half.
      const textBand = Rect.fromLTRB(0.12, 0.14, 0.86, 0.22);
      _paintRect(bytes, w, h, textBand, r: 30, g: 30, b: 30);

      // Black-and-white wireframe drawing at bottom half outside text rects.
      _paintRect(
        bytes,
        w,
        h,
        const Rect.fromLTRB(0.24, 0.50, 0.72, 0.72),
        r: 20,
        g: 20,
        b: 20,
      );

      final analysis = PdfPageImageRegionDetector.detectFromRgba(
        rgbaBytes: bytes,
        width: w,
        height: h,
        normalizedTextLineRects: const [textBand],
      );

      expect(analysis.imageRegions, isNotEmpty);
      expect(
        analysis.imageRegions.any((r) => r.overlaps(textBand)),
        isFalse,
      );
      expect(
        analysis.imageRegions.any(
          (r) => r.overlaps(const Rect.fromLTRB(0.30, 0.55, 0.65, 0.68)),
        ),
        isTrue,
      );
    });

    test('marks already-dark decorative pages as isAlreadyDarkPage and ignores specks',
        () {
      const w = 96;
      const h = 128;
      final darkBytes = _solidRgba(w, h, r: 24, g: 24, b: 28);
      final darkAnalysis = PdfPageImageRegionDetector.detectFromRgba(
        rgbaBytes: darkBytes,
        width: w,
        height: h,
      );
      expect(darkAnalysis.isAlreadyDarkPage, isTrue);

      final whiteWithSpeck = _solidRgba(w, h, r: 255, g: 255, b: 255);
      _paintRect(
        whiteWithSpeck,
        w,
        h,
        const Rect.fromLTRB(0.48, 0.48, 0.50, 0.50),
        r: 210,
        g: 40,
        b: 40,
      );
      final speckAnalysis = PdfPageImageRegionDetector.detectFromRgba(
        rgbaBytes: whiteWithSpeck,
        width: w,
        height: h,
      );
      expect(speckAnalysis.imageRegions, isEmpty);
    });
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/features/library_import/domain/spine_color_extractor.dart';

void main() {
  test('ignores pure white background and extracts dominant saturated color', () {
    // 4 pixels BGRA8888: 2 white background pixels + 2 warm terracotta pixels.
    final pixels = Uint8List.fromList([
      255, 255, 255, 255, // white
      255, 255, 255, 255, // white
      45, 70, 155, 255, // B=45, G=70, R=155 -> #9B462D
      45, 70, 155, 255,
    ]);

    final hex = SpineColorExtractor.fromBgra8888(
      pixels,
      fallbackSeed: 'seed-1',
      sampleStepBytes: 4,
    );
    expect(hex, equals('#9B462D'));
  });

  test('returns deterministic fallback for monochrome white page', () {
    final whiteOnly = Uint8List.fromList([
      255, 255, 255, 255,
      250, 250, 250, 255,
    ]);

    final first = SpineColorExtractor.fromBgra8888(
      whiteOnly,
      fallbackSeed: 'abc123',
      sampleStepBytes: 4,
    );
    final second = SpineColorExtractor.fromBgra8888(
      whiteOnly,
      fallbackSeed: 'abc123',
      sampleStepBytes: 4,
    );
    expect(first, equals(second));
    expect(first, startsWith('#'));
  });
}

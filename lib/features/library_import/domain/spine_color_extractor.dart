import 'dart:typed_data';

/// Extracts a pleasant, saturated book-spine hex color from cover pixel data,
/// ignoring white paper backgrounds and pure black shadows.
class SpineColorExtractor {
  const SpineColorExtractor._();

  static const List<String> _fallbackPalette = [
    '#7F3F2B',
    '#2F5249',
    '#324A6D',
    '#6B425B',
    '#8C6239',
    '#4A5859',
  ];

  /// Computes a spine hex color (`#RRGGBB`) from raw [bgraBytes] (`BGRA8888`).
  static String fromBgra8888(
    Uint8List bgraBytes, {
    required String fallbackSeed,
    int sampleStepBytes = 16,
  }) {
    if (bgraBytes.length < 4) {
      return fallbackForSeed(fallbackSeed);
    }

    final bucketCounts = <int, int>{};
    final bucketRedSum = <int, int>{};
    final bucketGreenSum = <int, int>{};
    final bucketBlueSum = <int, int>{};

    final step = sampleStepBytes < 4 ? 4 : (sampleStepBytes - sampleStepBytes % 4);
    for (var i = 0; i + 3 < bgraBytes.length; i += step) {
      final b = bgraBytes[i];
      final g = bgraBytes[i + 1];
      final r = bgraBytes[i + 2];
      final a = bgraBytes[i + 3];

      if (a < 180) continue;

      final maxChannel = r > g ? (r > b ? r : b) : (g > b ? g : b);
      final minChannel = r < g ? (r < b ? r : b) : (g < b ? g : b);
      final luminance = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0;

      // Skip near-white page margins and near-black text/shadows.
      if (luminance > 0.88 || luminance < 0.08) continue;

      // Prefer colors with at least mild chromaticity over neutral grays.
      final saturationWeight = (maxChannel - minChannel) > 22 ? 3 : 1;

      // Quantize into 4-bit per channel buckets (4096 buckets).
      final key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
      bucketCounts[key] = (bucketCounts[key] ?? 0) + saturationWeight;
      bucketRedSum[key] = (bucketRedSum[key] ?? 0) + r * saturationWeight;
      bucketGreenSum[key] = (bucketGreenSum[key] ?? 0) + g * saturationWeight;
      bucketBlueSum[key] = (bucketBlueSum[key] ?? 0) + b * saturationWeight;
    }

    if (bucketCounts.isEmpty) {
      return fallbackForSeed(fallbackSeed);
    }

    var bestKey = bucketCounts.keys.first;
    var bestScore = -1;
    for (final entry in bucketCounts.entries) {
      if (entry.value > bestScore) {
        bestScore = entry.value;
        bestKey = entry.key;
      }
    }

    final totalWeight = bucketCounts[bestKey]!;
    final avgR = (bucketRedSum[bestKey]! ~/ totalWeight).clamp(0, 255);
    final avgG = (bucketGreenSum[bestKey]! ~/ totalWeight).clamp(0, 255);
    final avgB = (bucketBlueSum[bestKey]! ~/ totalWeight).clamp(0, 255);

    return _toHex(avgR, avgG, avgB);
  }

  /// Deterministically picks a warm spine color when the cover is monochrome.
  static String fallbackForSeed(String seed) {
    var hash = 0;
    for (final code in seed.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return _fallbackPalette[hash % _fallbackPalette.length];
  }

  static String _toHex(int r, int g, int b) {
    final hr = r.toRadixString(16).padLeft(2, '0').toUpperCase();
    final hg = g.toRadixString(16).padLeft(2, '0').toUpperCase();
    final hb = b.toRadixString(16).padLeft(2, '0').toUpperCase();
    return '#$hr$hg$hb';
  }
}

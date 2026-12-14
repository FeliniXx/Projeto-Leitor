import 'package:material_ui/material_ui.dart';

import '../../../app/theme/reading_themes.dart';

/// Builds color-adjustment matrices for comfortable reading profiles on PDF pages.
class ReaderColorFilter {
  const ReaderColorFilter._();

  static String labelFor(ReadingColorProfile profile) {
    switch (profile) {
      case ReadingColorProfile.naturalPaper:
        return 'Papel Natural';
      case ReadingColorProfile.sepia:
        return 'Sépia';
      case ReadingColorProfile.night:
        return 'Noturno';
      case ReadingColorProfile.highContrast:
        return 'Alto Contraste';
    }
  }

  static bool isDarkProfile(ReadingColorProfile profile) =>
      profile == ReadingColorProfile.night ||
      profile == ReadingColorProfile.highContrast;

  static Color pagePaperColorFor(ReadingColorProfile profile) {
    return switch (profile) {
      ReadingColorProfile.naturalPaper => const Color(0xFFFAF6EE),
      ReadingColorProfile.sepia => const Color(0xFFF1E4C9),
      ReadingColorProfile.night => const Color(0xFF181614),
      ReadingColorProfile.highContrast => const Color(0xFF000000),
    };
  }

  static Color curlBackPaperColorFor(ReadingColorProfile profile) {
    return switch (profile) {
      ReadingColorProfile.naturalPaper => const Color(0xFFEDE4D3),
      ReadingColorProfile.sepia => const Color(0xFFE2D1B0),
      ReadingColorProfile.night => const Color(0xFF262320),
      ReadingColorProfile.highContrast => const Color(0xFF1B1B1B),
    };
  }

  /// Non-inverting tint applied over preserved images/illustrations in dark
  /// profiles so photographs and charts keep natural colors without glare.
  static ColorFilter? preservedImageFilterFor(ReadingColorProfile profile) {
    return switch (profile) {
      ReadingColorProfile.night => const ColorFilter.matrix(<double>[
          0.92, 0,    0,    0, 0,
          0,    0.92, 0,    0, 0,
          0,    0,    0.92, 0, 0,
          0,    0,    0,    1, 0,
        ]),
      _ => null,
    };
  }

  static ColorFilter? forProfile(ReadingColorProfile profile) {
    switch (profile) {
      case ReadingColorProfile.naturalPaper:
        return const ColorFilter.mode(
          Color(0x0EE6D2AE),
          BlendMode.multiply,
        );
      case ReadingColorProfile.sepia:
        return const ColorFilter.matrix(<double>[
          0.92, 0.04, 0.02, 0, 10,
          0.02, 0.86, 0.02, 0, 6,
          0.00, 0.03, 0.72, 0, -4,
          0,    0,    0,    1, 0,
        ]);
      case ReadingColorProfile.night:
        // Soft dark inversion: white paper -> #181614, black ink -> warm #E4DDD0.
        return const ColorFilter.matrix(<double>[
          -0.82, 0,     0,     0, 232,
          0,     -0.82, 0,     0, 224,
          0,     0,     -0.80, 0, 210,
          0,     0,     0,     1, 0,
        ]);
      case ReadingColorProfile.highContrast:
        return const ColorFilter.matrix(<double>[
          -1, 0,  0,  0, 255,
          0,  -1, 0,  0, 255,
          0,  0,  -1, 0, 255,
          0,  0,  0,  1, 0,
        ]);
    }
  }
}

/// Pure pagination math for single-page vs. physical two-page spread layouts.
class ReaderSpreadHelper {
  const ReaderSpreadHelper._();

  static int spreadCount({
    required int totalPages,
    required bool isDoublePage,
  }) {
    if (totalPages <= 0) return 0;
    if (!isDoublePage) return totalPages;
    return (totalPages + 1) ~/ 2;
  }

  /// Returns 1-based page numbers visible in [spreadIndex].
  static List<int> pagesForSpread({
    required int spreadIndex,
    required int totalPages,
    required bool isDoublePage,
  }) {
    if (totalPages <= 0 || spreadIndex < 0) return const [];
    if (!isDoublePage) {
      final page = spreadIndex + 1;
      return page <= totalPages ? [page] : const [];
    }

    final firstPage = spreadIndex * 2 + 1;
    if (firstPage > totalPages) return const [];
    final secondPage = firstPage + 1;
    if (secondPage <= totalPages) {
      return [firstPage, secondPage];
    }
    return [firstPage];
  }

  /// Maps a 1-based [pageNumber] to its corresponding 0-based spread index.
  static int spreadIndexForPage({
    required int pageNumber,
    required int totalPages,
    required bool isDoublePage,
  }) {
    if (totalPages <= 0) return 0;
    final clamped = pageNumber.clamp(1, totalPages);
    if (!isDoublePage) return clamped - 1;
    return (clamped - 1) ~/ 2;
  }
}

import 'package:material_ui/material_ui.dart';

/// Visual color profiles for the book-like reader and warm bookshelf surfaces.
enum ReadingColorProfile {
  naturalPaper,
  sepia,
  night,
  highContrast,
}

class AppPalettes {
  const AppPalettes._();

  static const Color warmWoodLight = Color(0xFFF3ECE1);
  static const Color warmWoodSurface = Color(0xFFE7DBC8);
  static const Color shelfLedge = Color(0xFFC5A888);
  static const Color inkPrimary = Color(0xFF231F1B);
  static const Color ribbonRed = Color(0xFFB3261E);

  static ThemeData buildShelfTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7A4E2D),
      surface: warmWoodLight,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: warmWoodLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: warmWoodLight,
        foregroundColor: inkPrimary,
        elevation: 0,
      ),
    );
  }

  static Color backgroundFor(ReadingColorProfile profile) {
    switch (profile) {
      case ReadingColorProfile.naturalPaper:
        return const Color(0xFFFAF6EE);
      case ReadingColorProfile.sepia:
        return const Color(0xFFF2E5CC);
      case ReadingColorProfile.night:
        return const Color(0xFF141312);
      case ReadingColorProfile.highContrast:
        return Colors.black;
    }
  }
}

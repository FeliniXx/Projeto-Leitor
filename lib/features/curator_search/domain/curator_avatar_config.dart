import 'dart:convert';
import 'dart:ui';

enum CuratorBodyStyle {
  librarian('librarian', 'Bibliotecário'),
  owl('owl', 'Coruja'),
  clip('clip', 'Clipe'),
  cat('cat', 'Gato'),
  book('book', 'Livro');

  const CuratorBodyStyle(this.storageValue, this.label);
  final String storageValue;
  final String label;

  static CuratorBodyStyle fromStorage(String? value) =>
      CuratorBodyStyle.values.firstWhere(
        (e) => e.storageValue == value,
        orElse: () => CuratorBodyStyle.librarian,
      );
}

enum CuratorEyeStyle {
  curious('curious', 'Curiosos'),
  serene('serene', 'Serenos'),
  focused('focused', 'Focados'),
  sparkle('sparkle', 'Brilhantes');

  const CuratorEyeStyle(this.storageValue, this.label);
  final String storageValue;
  final String label;

  static CuratorEyeStyle fromStorage(String? value) =>
      CuratorEyeStyle.values.firstWhere(
        (e) => e.storageValue == value,
        orElse: () => CuratorEyeStyle.curious,
      );
}

enum CuratorGlassesStyle {
  none('none', 'Sem óculos'),
  round('round', 'Redondos'),
  square('square', 'Retangulares'),
  monocle('monocle', 'Monóculo');

  const CuratorGlassesStyle(this.storageValue, this.label);
  final String storageValue;
  final String label;

  static CuratorGlassesStyle fromStorage(String? value) =>
      CuratorGlassesStyle.values.firstWhere(
        (e) => e.storageValue == value,
        orElse: () => CuratorGlassesStyle.round,
      );
}

enum CuratorHatStyle {
  none('none', 'Nenhum'),
  gradCap('gradCap', 'Capelo'),
  beret('beret', 'Boina'),
  wizard('wizard', 'Mago');

  const CuratorHatStyle(this.storageValue, this.label);
  final String storageValue;
  final String label;

  static CuratorHatStyle fromStorage(String? value) =>
      CuratorHatStyle.values.firstWhere(
        (e) => e.storageValue == value,
        orElse: () => CuratorHatStyle.none,
      );
}

/// Persisted physiognomy configuration of the Curator avatar.
class CuratorAvatarConfig {
  const CuratorAvatarConfig({
    this.body = CuratorBodyStyle.librarian,
    this.eyes = CuratorEyeStyle.curious,
    this.glasses = CuratorGlassesStyle.none,
    this.hat = CuratorHatStyle.none,
    this.accentHex = '#9E7852',
  });

  final CuratorBodyStyle body;
  final CuratorEyeStyle eyes;
  final CuratorGlassesStyle glasses;
  final CuratorHatStyle hat;
  final String accentHex;

  Color get accentColor {
    final clean = accentHex.replaceFirst('#', '').trim();
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFF9E7852);
  }

  CuratorAvatarConfig copyWith({
    CuratorBodyStyle? body,
    CuratorEyeStyle? eyes,
    CuratorGlassesStyle? glasses,
    CuratorHatStyle? hat,
    String? accentHex,
  }) {
    return CuratorAvatarConfig(
      body: body ?? this.body,
      eyes: eyes ?? this.eyes,
      glasses: glasses ?? this.glasses,
      hat: hat ?? this.hat,
      accentHex: accentHex ?? this.accentHex,
    );
  }

  String toJsonString() => jsonEncode({
        'body': body.storageValue,
        'eyes': eyes.storageValue,
        'glasses': glasses.storageValue,
        'hat': hat.storageValue,
        'accent': accentHex,
      });

  static CuratorAvatarConfig fromJsonString(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return CuratorAvatarConfig(
        body: CuratorBodyStyle.fromStorage(m['body'] as String?),
        eyes: CuratorEyeStyle.fromStorage(m['eyes'] as String?),
        glasses: CuratorGlassesStyle.fromStorage(m['glasses'] as String?),
        hat: CuratorHatStyle.fromStorage(m['hat'] as String?),
        accentHex: (m['accent'] as String?) ?? '#9E7852',
      );
    } catch (_) {
      return const CuratorAvatarConfig();
    }
  }
}

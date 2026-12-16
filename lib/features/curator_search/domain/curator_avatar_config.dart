import 'dart:convert';

/// Character who opens the library doors and greets the reader.
///
/// To add one, append an entry and ship its two assets, named after
/// [storageValue]: the 16:9 entrance video in `assets/flow/videos/` and a
/// square portrait in `assets/flow/characters/`.
enum CuratorCharacter {
  bookseller('bookseller', 'Livreiro', 0.15),
  librarian('librarian', 'Bibliotecária', 0.15);

  const CuratorCharacter(this.storageValue, this.label, this.entranceFocusX);

  final String storageValue;
  final String label;

  /// Horizontal crop focus (-1 left … 1 right) that keeps the character's
  /// face on a portrait screen when the landscape video is cropped.
  final double entranceFocusX;

  String get entranceVideoAsset =>
      'assets/flow/videos/entrance_$storageValue.mp4';
  String get portraitAsset => 'assets/flow/characters/$storageValue.jpg';

  static CuratorCharacter fromStorage(String? value) =>
      CuratorCharacter.values.firstWhere(
        (e) => e.storageValue == value,
        // Unknown or retired characters (the Professor) fall back to the
        // librarian, the one with the full reception artwork.
        orElse: () => CuratorCharacter.librarian,
      );
}

/// The Curator's look: which character greets the reader.
///
/// Profiles saved before the characters existed also stored a drawn avatar
/// (body, eyes, glasses, hat, colour); those keys are ignored when read.
class CuratorAvatarConfig {
  const CuratorAvatarConfig({this.character = CuratorCharacter.librarian});

  final CuratorCharacter character;

  CuratorAvatarConfig copyWith({CuratorCharacter? character}) =>
      CuratorAvatarConfig(character: character ?? this.character);

  String toJsonString() =>
      jsonEncode({'character': character.storageValue});

  static CuratorAvatarConfig fromJsonString(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return CuratorAvatarConfig(
        character: CuratorCharacter.fromStorage(m['character'] as String?),
      );
    } catch (_) {
      return const CuratorAvatarConfig();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is CuratorAvatarConfig && other.character == character;

  @override
  int get hashCode => character.hashCode;
}

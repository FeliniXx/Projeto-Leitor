import 'dart:ui';

import '../../curator_search/domain/curator_avatar_config.dart';
import 'bookshelf_metrics.dart';

/// Which painted reception the home shows, by how many books are being read.
enum ReceptionSceneState {
  /// Nothing being read: empty desk, the character points at "Importar".
  welcome,

  /// One to four books being read: they pile up on the desk.
  reading,

  /// More than four being read: the full, busy library.
  busy;

  static ReceptionSceneState forReadingCount(int count) {
    if (count <= 0) return welcome;
    if (count > 4) return busy;
    return reading;
  }

  int get artNumber => index + 1;
}

/// Shelves painted in one compartment of the scene, with the user's shelves
/// placed on it. Only the last compartment can hold several, when there are
/// more shelves than compartments.
class SceneShelfSlot {
  const SceneShelfSlot({required this.area, required this.groups});

  /// Compartment, in art pixels.
  final Rect area;
  final List<BookshelfGroup> groups;

  bool get isOverflow => groups.length > 1;

  String get label => isOverflow
      ? 'Mais ${groups.length} prateleiras'
      : groups.single.shelf.name;

  int get bookCount => groups.fold(0, (sum, group) => sum + group.books.length);
}

/// Layout of the painted reception: the character at the desk between
/// bookcases. All coordinates are pixels of the 2000 × 1125 artwork.
abstract final class ReceptionScene {
  static const Size artSize = Size(2000, 1125);

  /// Characters that already have reception artwork; the others borrow it.
  static const Set<CuratorCharacter> charactersWithArt = {
    CuratorCharacter.librarian,
  };

  static String artAsset(
    CuratorCharacter character,
    ReceptionSceneState state,
  ) {
    final painted = charactersWithArt.contains(character)
        ? character
        : CuratorCharacter.librarian;
    return 'assets/flow/scenes/reception_'
        '${painted.storageValue}_${state.artNumber}.jpg';
  }

  /// Bookcase compartments, left to right and top to bottom.
  static const List<Rect> shelfAreas = [
    Rect.fromLTWH(0, 30, 320, 210),
    Rect.fromLTWH(0, 290, 320, 245),
    Rect.fromLTWH(0, 590, 320, 245),
    Rect.fromLTWH(545, 60, 355, 195),
    Rect.fromLTWH(545, 320, 340, 225),
    Rect.fromLTWH(545, 600, 340, 215),
    Rect.fromLTWH(1460, 60, 200, 240),
    Rect.fromLTWH(1460, 340, 200, 205),
    Rect.fromLTWH(1460, 590, 200, 180),
  ];

  /// Just above the open hand of the welcoming pose.
  static const Offset importAnchor = Offset(500, 500);

  /// Pile of books being read, on the right of the desk.
  static const Rect deskPile = Rect.fromLTWH(1455, 830, 385, 240);

  /// The character, seated at the desk.
  static const Rect character = Rect.fromLTWH(880, 70, 540, 880);

  /// Left edge, in art pixels, of what the screen first shows when the scene
  /// is wider than the screen.
  static double initialLeft(ReceptionSceneState state) =>
      state == ReceptionSceneState.welcome ? 320 : 920;

  /// On the welcome, the view starts on the character's face and then glides
  /// to the hand holding the "Importar" button.
  static const double welcomeFirstLeft = 820;

  /// Places [groups] on the compartments in order; when there are more
  /// shelves than compartments, the last one gathers the rest.
  static List<SceneShelfSlot> placeShelves(List<BookshelfGroup> groups) {
    final slots = <SceneShelfSlot>[];
    for (var i = 0; i < groups.length && i < shelfAreas.length; i++) {
      final isLast = i == shelfAreas.length - 1;
      slots.add(
        SceneShelfSlot(
          area: shelfAreas[i],
          groups: isLast && groups.length > shelfAreas.length
              ? groups.sublist(i)
              : [groups[i]],
        ),
      );
    }
    return slots;
  }
}

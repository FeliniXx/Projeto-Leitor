import 'dart:math' as math;
import 'dart:ui';

import '../../../core/database/daos/books_dao.dart';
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

  /// The welcome has the pointing pose; reading and busy share the seated
  /// one, whose shelves and desk are dressed with the real books.
  int get artNumber => this == welcome ? 1 : 2;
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

  List<BookWithProgress> get books => [
        for (final group in groups) ...group.books,
      ];
}

/// A book standing on a painted shelf, in art pixels.
class SceneSpine {
  const SceneSpine({required this.rect, required this.item});

  final Rect rect;
  final BookWithProgress item;
}

/// What stands on one compartment: the spines that fit and, when there are
/// only a few, a bookend on each side to hold them up.
class ShelfDressing {
  const ShelfDressing({
    required this.spines,
    required this.bookends,
    this.style = BookendStyle.reader,
  });

  final List<SceneSpine> spines;

  /// Left one first when there are two; a lone one stands on the right.
  final List<Rect> bookends;
  final BookendStyle style;
}

/// Sculpted bookends; each shelf keeps the same one.
enum BookendStyle {
  /// Ceramic figure sitting against the books, reading.
  reader,

  /// Bronze thinker on a block.
  thinker,

  /// A lit little alley behind an arched front.
  nook,

  /// Modern arch beside a dark slab, a red ball on top.
  arch;

  /// Name shown in the shelf menu.
  String get label => switch (this) {
        reader => 'Leitor',
        thinker => 'Pensador',
        nook => 'Recanto',
        arch => 'Arco',
      };

  /// The reader's choice from [chosen] (by shelf id), else the one picked
  /// for the shelf.
  static BookendStyle resolve(String shelfId, Map<String, String> chosen) {
    final name = chosen[shelfId];
    for (final style in values) {
      if (style.name == name) return style;
    }
    return forShelf(shelfId);
  }

  static BookendStyle forShelf(String shelfId) {
    final hash = shelfId.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x7fffffff);
    return values[hash % values.length];
  }
}

/// Something to keep an unused compartment from looking abandoned.
enum ShelfDecoration { plant, vase, candle }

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
    // The right of this one is behind the character's arm.
    Rect.fromLTWH(545, 600, 225, 215),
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

  /// Where the pile stands: centre of its base on the desk.
  static const Offset pileBase = Offset(1640, 1078);

  /// Front face of a book lying on the desk: its spine's length and the
  /// book's thickness.
  static const Size lyingBook = Size(330, 52);

  /// How far the back of a lying book shows up and to the left: the cover on
  /// top and the page block at the left end.
  static const Offset lyingDepth = Offset(40, 26);

  /// At most this many books are piled up; the rest are counted on the tag.
  static const int maxPiled = 6;

  static const double _shelfPadding = 10;
  static const double _bookGap = 1.5;

  /// Lays [books] on [area] from the left, as many as fit, and fills the
  /// room left over with a bookend on each side, or one on the right when
  /// only one fits.
  static ShelfDressing dressShelf(
    Rect area,
    List<BookWithProgress> books, {
    BookendStyle style = BookendStyle.reader,
  }) {
    final maxHeight = area.height - 26;
    final k = math.min(1.0, maxHeight / 188);
    final endHeight = maxHeight * 0.8;
    final endWidth = endHeight * 0.55;
    final usable = area.width - 2 * _shelfPadding;

    // As many books as fit.
    final widths = <double>[];
    var used = 0.0;
    for (final item in books) {
      final w =
          BookshelfMetrics.spineThicknessForPages(item.book.pageCount) * k;
      if (used + w > usable) break;
      widths.add(w);
      used += w + _bookGap;
    }
    final room = usable - used;
    final ends = books.isEmpty
        ? 0
        : room >= 2 * (endWidth + _bookGap)
            ? 2
            : room >= endWidth + _bookGap
                ? 1
                : 0;

    final spines = <SceneSpine>[];
    final bookends = <Rect>[];
    Rect end(double x) =>
        Rect.fromLTWH(x, area.bottom - endHeight, endWidth, endHeight);
    var x = area.left + _shelfPadding;
    if (ends == 2) {
      bookends.add(end(x));
      x += endWidth + _bookGap;
    }
    for (var i = 0; i < widths.length; i++) {
      final height =
          BookshelfMetrics.spineHeightForBook(i, books[i].book.pageCount) * k;
      spines.add(
        SceneSpine(
          rect: Rect.fromLTWH(x, area.bottom - height, widths[i], height),
          item: books[i],
        ),
      );
      x += widths[i] + _bookGap;
    }
    if (ends > 0) bookends.add(end(x));
    return ShelfDressing(spines: spines, bookends: bookends, style: style);
  }

  static ShelfDecoration decorationFor(int compartment) =>
      ShelfDecoration.values[compartment % ShelfDecoration.values.length];

  /// Boxes of the books lying in the pile, bottom first, slightly
  /// staggered like a real stack. Each box holds the front face and the
  /// cover and pages seen behind it ([lyingDepth]).
  static List<Rect> pileRects(int count) {
    const offsets = [0.0, -16.0, 10.0, -8.0, 14.0, -12.0];
    return [
      for (var i = 0; i < math.min(count, maxPiled); i++)
        Rect.fromLTWH(
          pileBase.dx +
              offsets[i] -
              (lyingBook.width - i * 6) / 2 -
              lyingDepth.dx,
          pileBase.dy - lyingBook.height * (i + 1) - lyingDepth.dy,
          lyingBook.width - i * 6 + lyingDepth.dx,
          lyingBook.height + lyingDepth.dy,
        ),
    ];
  }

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

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/features/bookshelf/domain/bookshelf_metrics.dart';
import 'package:projeto_leitor/features/bookshelf/domain/reception_scene.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/revealing_book.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/scene_zoom_page.dart';
import 'package:projeto_leitor/features/curator_search/domain/curator_avatar_config.dart';

BookWithProgress _book(String id, {int pages = 200}) => BookWithProgress(
      book: Book(
        id: id,
        title: 'Livro $id',
        author: 'Autor',
        fileHash: 'hash-$id',
        spineColorHex: '#7F3F2B',
        pageCount: pages,
        readingStatus: 'unread',
        indexingStatus: 'pending',
        isFavorite: false,
        isToRead: false,
        isDownloaded: true,
        addedAt: 1,
        updatedAt: 1,
      ),
      progress: null,
    );

BookshelfGroup _group(String id, int books) => BookshelfGroup(
      shelf: Shelf(
        id: id,
        name: 'Prateleira $id',
        isAiGenerated: false,
        sortOrder: 0,
        updatedAt: 1,
      ),
      books: [for (var i = 0; i < books; i++) _book('$id-$i')],
    );

void main() {
  group('ReceptionScene', () {
    test('state follows how many books are being read', () {
      expect(
        ReceptionSceneState.forReadingCount(0),
        ReceptionSceneState.welcome,
      );
      expect(
        ReceptionSceneState.forReadingCount(1),
        ReceptionSceneState.reading,
      );
      expect(
        ReceptionSceneState.forReadingCount(4),
        ReceptionSceneState.reading,
      );
      expect(ReceptionSceneState.forReadingCount(5), ReceptionSceneState.busy);
    });

    test('each state has its own art; other characters borrow it', () {
      final arts = {
        for (final state in ReceptionSceneState.values)
          ReceptionScene.artAsset(CuratorCharacter.librarian, state),
      };
      expect(arts, hasLength(3));
      expect(
        ReceptionScene.artAsset(
          CuratorCharacter.professor,
          ReceptionSceneState.busy,
        ),
        ReceptionScene.artAsset(
          CuratorCharacter.librarian,
          ReceptionSceneState.busy,
        ),
      );
    });

    test('one shelf per compartment, the last gathers the rest', () {
      final few = ReceptionScene.placeShelves([_group('a', 2), _group('b', 1)]);
      expect(few, hasLength(2));
      expect(few.first.label, 'Prateleira a');
      expect(few.first.bookCount, 2);
      expect(few.any((slot) => slot.isOverflow), isFalse);

      final many = ReceptionScene.placeShelves([
        for (var i = 0; i < 12; i++) _group('s$i', 1),
      ]);
      expect(many, hasLength(ReceptionScene.shelfAreas.length));
      expect(many.last.isOverflow, isTrue);
      expect(many.last.groups, hasLength(4));
      expect(many.last.label, 'Mais 4 prateleiras');
      expect(many.last.bookCount, 4);
    });

    test('compartments, hand and desk lie inside the artwork', () {
      final art = Offset.zero & ReceptionScene.artSize;
      for (final area in ReceptionScene.shelfAreas) {
        expect(art.contains(area.topLeft) && art.contains(area.bottomRight),
            isTrue);
      }
      expect(art.contains(ReceptionScene.importAnchor), isTrue);
      expect(art.contains(ReceptionScene.deskPile.bottomRight), isTrue);
    });
  });

  group('RevealingBook', () {
    Widget host(BookWithProgress item, bool revealed) => MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: RevealingBook(
                item: item,
                height: 200,
                revealed: revealed,
                onTap: () {},
              ),
            ),
          ),
        );

    testWidgets('turns from spine to cover and back, always the same way',
        (tester) async {
      final item = _book('x', pages: 400);
      final finder = find.byKey(const ValueKey('revealing-book-x'));
      await tester.pumpWidget(host(item, false));
      final spine = tester.getSize(finder).width;
      const cover = 200 * RevealingBook.coverAspect;
      expect(spine, lessThan(cover / 2));

      await tester.pumpWidget(host(item, true));
      await tester.pump(RevealingBook.turnDuration ~/ 2);
      final halfway = tester.getSize(finder).width;
      // Mid-turn both faces show at an angle: wider than either alone
      // would be at that angle, never wider than both.
      expect(halfway, greaterThan(spine));
      expect(halfway, lessThan(spine + cover));
      await tester.pumpAndSettle();
      expect(tester.getSize(finder).width, closeTo(cover, 0.5));

      // Turning back passes through the same widths.
      await tester.pumpWidget(host(item, false));
      await tester.pump(RevealingBook.turnDuration ~/ 2);
      expect(tester.getSize(finder).width, closeTo(halfway, 6));
      await tester.pumpAndSettle();
      expect(tester.getSize(finder).width, closeTo(spine, 0.5));
    });

    testWidgets('the spine swings back to the left of the cover',
        (tester) async {
      final item = _book('y');
      await tester.pumpWidget(host(item, false));
      await tester.pumpWidget(host(item, true));
      await tester.pump(RevealingBook.turnDuration ~/ 2);
      final transforms = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byKey(const ValueKey('revealing-book-y')),
              matching: find.byType(Transform),
            ),
          )
          .toList();
      expect(transforms, hasLength(2));
      // Spine hinges on its right edge, cover on its left: they share it.
      expect(transforms[0].alignment, Alignment.centerRight);
      expect(transforms[1].alignment, Alignment.centerLeft);
    });
  });

  group('SceneZoomPage', () {
    testWidgets('a tap shows the cover, a second tap opens the book',
        (tester) async {
      BookWithProgress? opened;
      final books = [_book('a'), _book('b')];
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => openSceneZoom(
                      context,
                      artAsset: ReceptionScene.artAsset(
                        CuratorCharacter.librarian,
                        ReceptionSceneState.welcome,
                      ),
                      artRect: const Rect.fromLTWH(0, 0, 800, 450),
                      focus: const Rect.fromLTWH(10, 10, 120, 80),
                      title: 'Romance',
                      sections: (ref) => [SceneZoomSection(books: books)],
                      onOpenBook: (item) => opened = item,
                    ),
                    child: const Text('abrir'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('scene-zoom-title')), findsOneWidget);

      final bookA = find.byKey(const ValueKey('revealing-book-a'));
      final spineWidth = tester.getSize(bookA).width;
      await tester.tap(bookA);
      await tester.pumpAndSettle();
      expect(tester.getSize(bookA).width, greaterThan(spineWidth));
      expect(opened, isNull);

      // Tapping another book turns the first one back.
      await tester.tap(find.byKey(const ValueKey('revealing-book-b')));
      await tester.pumpAndSettle();
      expect(tester.getSize(bookA).width, closeTo(spineWidth, 0.5));

      await tester.tap(find.byKey(const ValueKey('revealing-book-b')));
      await tester.pumpAndSettle();
      expect(opened?.book.id, 'b');
      expect(find.byKey(const ValueKey('scene-zoom-title')), findsNothing);
    });
  });
}

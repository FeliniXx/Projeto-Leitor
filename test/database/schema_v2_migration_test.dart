import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';

import 'generated_migrations/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('migrates Drift v1 -> v2 preserving books, progress, annotations & sticky notes',
      () async {
    final schema = await verifier.schemaAt(1);
    final raw = schema.rawDatabase;
    final now = 1700000000000;

    // Seed v1 tables directly (downloaded book + cloud-only metadata book + progress + annotation + sticky note).
    raw.execute(
      '''
      INSERT INTO books (id, title, author, file_hash, local_pdf_path, cover_image_path, spine_color_hex, page_count, reading_status, indexing_status, cloud_provider, added_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        'b-local',
        'Dom Casmurro',
        'Machado de Assis',
        'hash-local-v1',
        '/vault/books/hash-local-v1.pdf',
        '/vault/covers/hash-local-v1.png',
        '#7F3F2B',
        220,
        'in_progress',
        'local_done',
        'local',
        now,
        now,
      ],
    );
    raw.execute(
      '''
      INSERT INTO books (id, title, author, file_hash, local_pdf_path, spine_color_hex, page_count, reading_status, indexing_status, cloud_provider, added_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        'b-cloud',
        'Memórias Póstumas',
        'Machado de Assis',
        'hash-cloud-v1',
        null,
        '#2F5249',
        260,
        'unread',
        'pending',
        'gdrive',
        now + 1,
        now + 1,
      ],
    );
    raw.execute(
      '''
      INSERT INTO reading_progresses (book_id, current_page, furthest_page, zoom_scale, viewport_offset_x, viewport_offset_y, total_reading_seconds, last_read_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      ['b-local', 42, 60, 1.25, 0.0, 0.0, 900, now + 50, now + 50],
    );
    raw.execute(
      '''
      INSERT INTO annotations (id, book_id, page_number, kind, color_hex, stroke_width, opacity, geometry_json, bounds_min_x, bounds_min_y, bounds_max_x, bounds_max_y, extracted_text, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        'ann-v1',
        'b-local',
        42,
        'magnetic_highlight',
        '#FFE066',
        12.0,
        0.36,
        '{"v":1,"rects":[]}',
        0.1,
        0.2,
        0.7,
        0.25,
        'Capitu tinha olhos de cigana oblíqua e dissimulada.',
        now + 60,
        now + 60,
      ],
    );
    raw.execute(
      '''
      INSERT INTO sticky_notes (id, book_id, page_number, anchor_annotation_id, rel_x, rel_y, color_hex, content, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        'note-v1',
        'b-local',
        42,
        'ann-v1',
        0.8,
        0.25,
        '#FFF3A8',
        'Nota importante da v1',
        now + 70,
        now + 70,
      ],
    );

    final db = AppDatabase.forTesting(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, 2);

    // 1. Existing books preserved & is_downloaded backfilled accurately.
    final localBook = await db.booksDao.findById('b-local');
    final cloudBook = await db.booksDao.findById('b-cloud');
    expect(localBook, isNotNull);
    expect(cloudBook, isNotNull);
    expect(localBook!.isDownloaded, isTrue);
    expect(localBook.isFavorite, isFalse);
    expect(localBook.isToRead, isFalse);
    expect(localBook.seriesName, isNull);
    expect(localBook.preferredTtsLanguage, isNull);
    expect(cloudBook!.isDownloaded, isFalse);

    // 2. Existing progress preserved with nullable TTS fields initialized.
    final progress = await (db.select(db.readingProgresses)
          ..where((t) => t.bookId.equals('b-local')))
        .getSingle();
    expect(progress.currentPage, equals(42));
    expect(progress.furthestPage, equals(60));
    expect(progress.totalReadingSeconds, equals(900));
    expect(progress.lastTtsPage, isNull);
    expect(progress.lastTtsSegmentIndex, isNull);

    // 3. Existing S Pen annotations and sticky notes preserved intact.
    final anns = await db.annotationsDao.watchPageAnnotations('b-local', 42).first;
    expect(anns, hasLength(1));
    expect(
      anns.single.extractedText,
      equals('Capitu tinha olhos de cigana oblíqua e dissimulada.'),
    );
    final notes = await db.annotationsDao.watchPageStickyNotes('b-local', 42).first;
    expect(notes, hasLength(1));
    expect(notes.single.content, equals('Nota importante da v1'));

    // 4. Exercise new v2 features post-migration: BookmarksDao, Series/Favorites/ToRead, TTS sync.
    await db.bookmarksDao.upsertBookmark(
      BookmarksCompanion.insert(
        id: 'bm-1',
        bookId: 'b-local',
        pageNumber: 42,
        label: 'Capítulo dos olhos de ressaca',
        note: const Value('Rever metáfora na segunda leitura'),
        createdAt: now + 100,
        updatedAt: now + 100,
      ),
    );
    await db.bookmarksDao.upsertBookmark(
      BookmarksCompanion.insert(
        id: 'bm-2',
        bookId: 'b-local',
        pageNumber: 12,
        label: 'Prólogo',
        createdAt: now + 105,
        updatedAt: now + 105,
      ),
    );

    var bookmarks = await db.bookmarksDao.getBookBookmarks('b-local');
    expect(bookmarks.map((b) => b.id), equals(['bm-2', 'bm-1']));

    await db.bookmarksDao.renameBookmark(
      'bm-2',
      label: 'Introdução',
      note: 'Atualizado',
    );
    await db.bookmarksDao.softDeleteBookmark('bm-1');
    bookmarks = await db.bookmarksDao.getBookBookmarks('b-local');
    expect(bookmarks.map((b) => b.label), equals(['Introdução']));
    expect(bookmarks.single.note, equals('Atualizado'));

    await db.booksDao.updateBookOrganization(
      bookId: 'b-local',
      seriesName: 'Trilogia Realista',
      seriesIndex: 1,
      isFavorite: true,
      isToRead: true,
      preferredTtsLanguage: 'pt-BR',
    );
    final favorites = await db.booksDao
        .watchFilteredBooks(
          const BookFilter(
            onlyFavorites: true,
            onlyToRead: true,
            seriesName: 'Trilogia Realista',
          ),
        )
        .first;
    expect(favorites, hasLength(1));
    expect(favorites.single.book.preferredTtsLanguage, equals('pt-BR'));
    expect(favorites.single.book.seriesIndex, equals(1));

    await db.booksDao.updateTtsSyncPosition(
      bookId: 'b-local',
      lastTtsPage: 43,
      lastTtsSegmentIndex: 4,
    );
    final updatedProgress = await (db.select(db.readingProgresses)
          ..where((t) => t.bookId.equals('b-local')))
        .getSingle();
    expect(updatedProgress.lastTtsPage, equals(43));
    expect(updatedProgress.lastTtsSegmentIndex, equals(4));
  });
}

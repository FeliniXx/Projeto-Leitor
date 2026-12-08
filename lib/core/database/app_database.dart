import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/annotations_dao.dart';
import 'daos/bookmarks_dao.dart';
import 'daos/books_dao.dart';
import 'daos/curator_dao.dart';
import 'daos/focus_dao.dart';
import 'daos/search_dao.dart';
import 'daos/sync_dao.dart';
import 'daos/tts_cache_dao.dart';
import 'tables/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Books,
    Shelves,
    BookShelves,
    ReadingProgresses,
    Annotations,
    StickyNotes,
    Bookmarks,
    DocumentChunks,
    BookTags,
    TtsAudioCaches,
    CuratorProfiles,
    FocusSessions,
    SyncQueueEntries,
  ],
  daos: [
    BooksDao,
    AnnotationsDao,
    BookmarksDao,
    SearchDao,
    CuratorDao,
    TtsCacheDao,
    FocusDao,
    SyncDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'projeto_leitor'));

  /// Constructor used in unit tests with an in-memory NativeDatabase.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexesAndFts();
          await _seedDefaults();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(books, books.seriesName);
            await m.addColumn(books, books.seriesIndex);
            await m.addColumn(books, books.isFavorite);
            await m.addColumn(books, books.isToRead);
            await m.addColumn(books, books.preferredTtsLanguage);
            await m.addColumn(books, books.isDownloaded);
            await m.addColumn(
              readingProgresses,
              readingProgresses.lastTtsPage,
            );
            await m.addColumn(
              readingProgresses,
              readingProgresses.lastTtsSegmentIndex,
            );
            await m.createTable(bookmarks);
            await _createBookmarksIndex();
            await customStatement('''
              UPDATE books
              SET is_downloaded = CASE
                WHEN local_pdf_path IS NOT NULL AND TRIM(local_pdf_path) != '' THEN 1
                ELSE 0
              END;
            ''');
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
          await customStatement('PRAGMA busy_timeout = 5000;');
          if (details.wasCreated) {
            await customStatement('PRAGMA journal_mode = WAL;');
          }
        },
      );

  Future<void> _createIndexesAndFts() async {
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_books_active_file_hash
      ON books(file_hash)
      WHERE deleted_at IS NULL;
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_annotations_book_page
      ON annotations(book_id, page_number)
      WHERE deleted_at IS NULL;
    ''');

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_sticky_book_page
      ON sticky_notes(book_id, page_number)
      WHERE deleted_at IS NULL;
    ''');

    await _createBookmarksIndex();

    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_chunks_book
      ON document_chunks(book_id);
    ''');

    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS document_chunks_fts USING fts5(
        content,
        chapter_title,
        content='document_chunks',
        content_rowid='id',
        tokenize='unicode61 remove_diacritics 2'
      );
    ''');

    // Keep FTS5 automatically synchronized with document_chunks.
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS document_chunks_ai AFTER INSERT ON document_chunks BEGIN
        INSERT INTO document_chunks_fts(rowid, content, chapter_title)
        VALUES (new.id, new.content, COALESCE(new.chapter_title, ''));
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS document_chunks_ad AFTER DELETE ON document_chunks BEGIN
        INSERT INTO document_chunks_fts(document_chunks_fts, rowid, content, chapter_title)
        VALUES ('delete', old.id, old.content, COALESCE(old.chapter_title, ''));
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS document_chunks_au AFTER UPDATE ON document_chunks BEGIN
        INSERT INTO document_chunks_fts(document_chunks_fts, rowid, content, chapter_title)
        VALUES ('delete', old.id, old.content, COALESCE(old.chapter_title, ''));
        INSERT INTO document_chunks_fts(rowid, content, chapter_title)
        VALUES (new.id, new.content, COALESCE(new.chapter_title, ''));
      END;
    ''');
  }

  Future<void> _createBookmarksIndex() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_bookmarks_book_page
      ON bookmarks(book_id, page_number)
      WHERE deleted_at IS NULL;
    ''');
  }

  Future<void> _seedDefaults() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(shelves).insert(
      ShelvesCompanion.insert(
        id: 'shelf_inbox',
        name: 'Recém-importados',
        isAiGenerated: const Value(false),
        sortOrder: const Value(0),
        updatedAt: now,
      ),
      mode: InsertMode.insertOrIgnore,
    );

    await into(curatorProfiles).insert(
      CuratorProfilesCompanion.insert(
        id: const Value('default'),
        name: const Value('Curador'),
        avatarConfigJson:
            '{"body":"librarian","eyes":"curious","glasses":"none","hat":"none","accent":"#9E7852"}',
        voiceTone: const Value('friendly'),
        updatedAt: now,
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }
}

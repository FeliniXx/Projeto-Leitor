import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';

part 'search_dao.g.dart';

/// Raw lexical hit returned by FTS5 BM25 query.
class LexicalSearchRow {
  const LexicalSearchRow({
    required this.chunkId,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.coverImagePath,
    required this.pageNumber,
    required this.chapterTitle,
    required this.chunkIndex,
    required this.content,
    required this.bm25Score,
    required this.rank,
  });

  final int chunkId;
  final String bookId;
  final String bookTitle;
  final String? bookAuthor;
  final String? coverImagePath;
  final int pageNumber;
  final String? chapterTitle;
  final int chunkIndex;
  final String content;

  /// Raw SQLite FTS5 `bm25()` value (more negative = stronger match).
  final double bm25Score;

  /// 1-based lexical rank.
  final int rank;
}

/// Candidate chunk row loaded with its serialized vector for cosine scoring.
class VectorCandidateRow {
  const VectorCandidateRow({
    required this.chunkId,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.coverImagePath,
    required this.pageNumber,
    required this.chapterTitle,
    required this.chunkIndex,
    required this.content,
    required this.embeddingBytes,
    required this.embeddingModel,
  });

  final int chunkId;
  final String bookId;
  final String bookTitle;
  final String? bookAuthor;
  final String? coverImagePath;
  final int pageNumber;
  final String? chapterTitle;
  final int chunkIndex;
  final String content;
  final Uint8List embeddingBytes;
  final String? embeddingModel;
}

@DriftAccessor(tables: [Books, DocumentChunks])
class SearchDao extends DatabaseAccessor<AppDatabase> with _$SearchDaoMixin {
  SearchDao(super.db);

  /// Atomically replaces all indexed chunks for [bookId] in batches and updates
  /// the book's [indexingStatus] (and optional [aiSummary]).
  Future<void> replaceBookChunksAndMarkIndexed({
    required String bookId,
    required List<DocumentChunksCompanion> chunks,
    IndexingStatus indexingStatus = IndexingStatus.localDone,
    String? aiSummary,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      await (delete(documentChunks)
            ..where((tbl) => tbl.bookId.equals(bookId)))
          .go();

      const batchSize = 80;
      for (var i = 0; i < chunks.length; i += batchSize) {
        final end =
            (i + batchSize < chunks.length) ? i + batchSize : chunks.length;
        await batch((b) {
          b.insertAll(documentChunks, chunks.sublist(i, end));
        });
      }

      await (update(books)..where((tbl) => tbl.id.equals(bookId))).write(
        BooksCompanion(
          indexingStatus: Value(indexingStatus.storageValue),
          aiSummary: aiSummary != null ? Value(aiSummary) : const Value.absent(),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Counts indexed chunks belonging to [bookId].
  Future<int> countChunksForBook(String bookId) async {
    final row = await customSelect(
      'SELECT COUNT(*) AS cnt FROM document_chunks WHERE book_id = ?',
      variables: [Variable.withString(bookId)],
      readsFrom: {documentChunks},
    ).getSingle();
    return row.read<int>('cnt');
  }

  /// Loads sample excerpts for [bookId] ordered sequentially from the start.
  Future<List<DocumentChunk>> getRepresentativeChunks(
    String bookId, {
    int limit = 5,
  }) {
    return (select(documentChunks)
          ..where((tbl) => tbl.bookId.equals(bookId))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.chunkIndex)])
          ..limit(limit))
        .get();
  }

  /// Sanitizes user input into a safe FTS5 `OR` prefix query so special
  /// punctuation (`"`, `*`, `-`, `:`) never throws a SQLite syntax error.
  static String buildSafeFtsQuery(String rawQuery) {
    final cleaned = rawQuery
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .trim();
    if (cleaned.isEmpty) return '';
    final tokens = cleaned
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 2)
        .take(10)
        .map((t) => '"$t"*')
        .toList();
    if (tokens.isEmpty) {
      final fallback = cleaned.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
      return fallback.map((t) => '"$t"*').join(' OR ');
    }
    return tokens.join(' OR ');
  }

  /// Performs FTS5 lexical BM25 search across active (non-deleted) books.
  Future<List<LexicalSearchRow>> searchLexicalBm25(
    String rawQuery, {
    String? bookId,
    int limit = 30,
  }) async {
    final ftsQuery = buildSafeFtsQuery(rawQuery);
    if (ftsQuery.isEmpty) return const [];

    final filterBookSql = bookId != null ? 'AND dc.book_id = ?' : '';
    final variables = <Variable<Object>>[
      Variable.withString(ftsQuery),
      if (bookId != null) Variable.withString(bookId),
      Variable.withInt(limit),
    ];

    final rows = await customSelect(
      '''
      SELECT
        dc.id AS chunk_id,
        dc.book_id AS book_id,
        b.title AS book_title,
        b.author AS book_author,
        b.cover_image_path AS cover_image_path,
        dc.page_number AS page_number,
        dc.chapter_title AS chapter_title,
        dc.chunk_index AS chunk_index,
        dc.content AS content,
        bm25(document_chunks_fts) AS bm25_score
      FROM document_chunks_fts
      INNER JOIN document_chunks dc ON dc.id = document_chunks_fts.rowid
      INNER JOIN books b ON b.id = dc.book_id
      WHERE document_chunks_fts MATCH ?
        AND b.deleted_at IS NULL
        $filterBookSql
      ORDER BY bm25(document_chunks_fts) ASC
      LIMIT ?
      ''',
      variables: variables,
      readsFrom: {documentChunks, books},
    ).get();

    final results = <LexicalSearchRow>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      results.add(
        LexicalSearchRow(
          chunkId: r.read<int>('chunk_id'),
          bookId: r.read<String>('book_id'),
          bookTitle: r.read<String>('book_title'),
          bookAuthor: r.readNullable<String>('book_author'),
          coverImagePath: r.readNullable<String>('cover_image_path'),
          pageNumber: r.read<int>('page_number'),
          chapterTitle: r.readNullable<String>('chapter_title'),
          chunkIndex: r.read<int>('chunk_index'),
          content: r.read<String>('content'),
          bm25Score: r.read<double>('bm25_score'),
          rank: i + 1,
        ),
      );
    }
    return results;
  }

  /// Loads vector-enabled chunks for semantic cosine scoring.
  Future<List<VectorCandidateRow>> loadVectorCandidates({
    String? bookId,
    String? embeddingModel,
  }) async {
    final clauses = <String>[
      'dc.embedding_blob IS NOT NULL',
      'b.deleted_at IS NULL',
    ];
    final variables = <Variable<Object>>[];

    if (bookId != null) {
      clauses.add('dc.book_id = ?');
      variables.add(Variable.withString(bookId));
    }
    if (embeddingModel != null) {
      clauses.add('dc.embedding_model = ?');
      variables.add(Variable.withString(embeddingModel));
    }

    final rows = await customSelect(
      '''
      SELECT
        dc.id AS chunk_id,
        dc.book_id AS book_id,
        b.title AS book_title,
        b.author AS book_author,
        b.cover_image_path AS cover_image_path,
        dc.page_number AS page_number,
        dc.chapter_title AS chapter_title,
        dc.chunk_index AS chunk_index,
        dc.content AS content,
        dc.embedding_blob AS embedding_blob,
        dc.embedding_model AS embedding_model
      FROM document_chunks dc
      INNER JOIN books b ON b.id = dc.book_id
      WHERE ${clauses.join(' AND ')}
      ''',
      variables: variables,
      readsFrom: {documentChunks, books},
    ).get();

    return rows
        .map(
          (r) => VectorCandidateRow(
            chunkId: r.read<int>('chunk_id'),
            bookId: r.read<String>('book_id'),
            bookTitle: r.read<String>('book_title'),
            bookAuthor: r.readNullable<String>('book_author'),
            coverImagePath: r.readNullable<String>('cover_image_path'),
            pageNumber: r.read<int>('page_number'),
            chapterTitle: r.readNullable<String>('chapter_title'),
            chunkIndex: r.read<int>('chunk_index'),
            content: r.read<String>('content'),
            embeddingBytes: r.read<Uint8List>('embedding_blob'),
            embeddingModel: r.readNullable<String>('embedding_model'),
          ),
        )
        .toList(growable: false);
  }
}

import 'dart:isolate';
import 'dart:typed_data';

import '../../../core/database/daos/search_dao.dart';
import '../../ai_indexing/domain/embedding_provider.dart';

/// Unified search match combining FTS5 BM25 lexical rank and vector cosine rank.
class SearchHit {
  const SearchHit({
    required this.chunkId,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.coverImagePath,
    required this.pageNumber,
    required this.chapterTitle,
    required this.snippet,
    required this.rrfScore,
    this.bm25Rank,
    this.vectorRank,
    this.cosineScore,
  });

  final int chunkId;
  final String bookId;
  final String bookTitle;
  final String? bookAuthor;
  final String? coverImagePath;
  final int pageNumber;
  final String? chapterTitle;
  final String snippet;

  /// Reciprocal Rank Fusion combined score.
  final double rrfScore;

  /// 1-based lexical rank (null if matched only semantically).
  final int? bm25Rank;

  /// 1-based semantic rank (null if matched only lexically).
  final int? vectorRank;

  /// Cosine similarity in `[-1, 1]` when scored against an embedding.
  final double? cosineScore;

  bool get isHybridMatch => bm25Rank != null && vectorRank != null;
}

class _VectorScoredItem {
  const _VectorScoredItem({
    required this.index,
    required this.cosineScore,
  });

  final int index;
  final double cosineScore;
}

/// Hybrid retrieval engine fusing SQLite FTS5 (`bm25`) and dense vector cosine
/// similarity via **Reciprocal Rank Fusion (RRF)**.
class HybridSearchEngine {
  const HybridSearchEngine({
    required SearchDao searchDao,
    required EmbeddingProvider embeddingProvider,
    this.rrfK = 60,
    this.lexicalWeight = 1.0,
    this.vectorWeight = 1.15,
    this.minCosineThreshold = 0.14,
  })  : _searchDao = searchDao,
        _embeddingProvider = embeddingProvider;

  final SearchDao _searchDao;
  final EmbeddingProvider _embeddingProvider;
  final int rrfK;
  final double lexicalWeight;
  final double vectorWeight;
  final double minCosineThreshold;

  Future<List<SearchHit>> search(
    String query, {
    String? bookId,
    int limit = 20,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    // Execute FTS5 lexical retrieval and query embedding concurrently.
    final lexicalFuture = _searchDao.searchLexicalBm25(
      trimmed,
      bookId: bookId,
      limit: limit * 2,
    );
    final queryVecFuture = _embeddingProvider.embed(trimmed);
    final candidatesFuture = _searchDao.loadVectorCandidates(
      bookId: bookId,
      embeddingModel: _embeddingProvider.modelId,
    );

    final lexicalRows = await lexicalFuture;
    final queryVec = await queryVecFuture;
    final vectorCandidates = await candidatesFuture;

    // Score vector candidates (offloaded to Isolate when candidate set is large).
    final topVectorItems = await _scoreVectors(
      queryVec: queryVec,
      candidates: vectorCandidates,
      minCosine: minCosineThreshold,
      topK: limit * 2,
    );

    final fusedMap = <int, _MutableHit>{};

    for (final row in lexicalRows) {
      fusedMap[row.chunkId] = _MutableHit(
        chunkId: row.chunkId,
        bookId: row.bookId,
        bookTitle: row.bookTitle,
        bookAuthor: row.bookAuthor,
        coverImagePath: row.coverImagePath,
        pageNumber: row.pageNumber,
        chapterTitle: row.chapterTitle,
        content: row.content,
        bm25Rank: row.rank,
        rrfScore: lexicalWeight / (rrfK + row.rank),
      );
    }

    for (var rankIdx = 0; rankIdx < topVectorItems.length; rankIdx++) {
      final scored = topVectorItems[rankIdx];
      final candidate = vectorCandidates[scored.index];
      final vectorRank = rankIdx + 1;
      final vecContribution = vectorWeight / (rrfK + vectorRank);

      final existing = fusedMap[candidate.chunkId];
      if (existing != null) {
        existing.vectorRank = vectorRank;
        existing.cosineScore = scored.cosineScore;
        existing.rrfScore += vecContribution;
      } else {
        fusedMap[candidate.chunkId] = _MutableHit(
          chunkId: candidate.chunkId,
          bookId: candidate.bookId,
          bookTitle: candidate.bookTitle,
          bookAuthor: candidate.bookAuthor,
          coverImagePath: candidate.coverImagePath,
          pageNumber: candidate.pageNumber,
          chapterTitle: candidate.chapterTitle,
          content: candidate.content,
          vectorRank: vectorRank,
          cosineScore: scored.cosineScore,
          rrfScore: vecContribution,
        );
      }
    }

    final sorted = fusedMap.values.toList()
      ..sort((a, b) => b.rrfScore.compareTo(a.rrfScore));

    return sorted
        .take(limit)
        .map((h) => h.toHit(trimmed))
        .toList(growable: false);
  }

  Future<List<_VectorScoredItem>> _scoreVectors({
    required Float32List queryVec,
    required List<VectorCandidateRow> candidates,
    required double minCosine,
    required int topK,
  }) async {
    if (candidates.isEmpty || queryVec.isEmpty) return const [];

    List<_VectorScoredItem> computeScores(
      List<Uint8List> blobs,
      Float32List q,
      double minCos,
      int maxItems,
    ) {
      final scored = <_VectorScoredItem>[];
      for (var i = 0; i < blobs.length; i++) {
        final vec = VectorCodec.fromBytes(blobs[i]);
        if (vec.isEmpty) continue;
        final cos = VectorCodec.dotProduct(q, vec);
        if (cos >= minCos) {
          scored.add(_VectorScoredItem(index: i, cosineScore: cos));
        }
      }
      scored.sort((a, b) => b.cosineScore.compareTo(a.cosineScore));
      if (scored.length > maxItems) {
        return scored.sublist(0, maxItems);
      }
      return scored;
    }

    final blobs = candidates.map((c) => c.embeddingBytes).toList(growable: false);
    if (blobs.length > 150) {
      return Isolate.run(() => computeScores(blobs, queryVec, minCosine, topK));
    }
    return computeScores(blobs, queryVec, minCosine, topK);
  }
}

class _MutableHit {
  _MutableHit({
    required this.chunkId,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.coverImagePath,
    required this.pageNumber,
    required this.chapterTitle,
    required this.content,
    required this.rrfScore,
    this.bm25Rank,
    this.vectorRank,
    this.cosineScore,
  });

  final int chunkId;
  final String bookId;
  final String bookTitle;
  final String? bookAuthor;
  final String? coverImagePath;
  final int pageNumber;
  final String? chapterTitle;
  final String content;
  int? bm25Rank;
  int? vectorRank;
  double? cosineScore;
  double rrfScore;

  SearchHit toHit(String query) {
    final snippet = _extractBestSnippet(content, query);
    return SearchHit(
      chunkId: chunkId,
      bookId: bookId,
      bookTitle: bookTitle,
      bookAuthor: bookAuthor,
      coverImagePath: coverImagePath,
      pageNumber: pageNumber,
      chapterTitle: chapterTitle,
      snippet: snippet,
      rrfScore: rrfScore,
      bm25Rank: bm25Rank,
      vectorRank: vectorRank,
      cosineScore: cosineScore,
    );
  }

  static String _extractBestSnippet(String content, String query) {
    const maxLen = 220;
    if (content.length <= maxLen) return content;

    final lower = content.toLowerCase();
    final terms = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 3);
    var matchOffset = -1;
    for (final term in terms) {
      final idx = lower.indexOf(term);
      if (idx >= 0) {
        matchOffset = idx;
        break;
      }
    }

    if (matchOffset < 0) {
      return '${content.substring(0, maxLen)}…';
    }
    final start = (matchOffset - 60).clamp(0, content.length);
    final end = (start + maxLen).clamp(start, content.length);
    final prefix = start > 0 ? '…' : '';
    final suffix = end < content.length ? '…' : '';
    return '$prefix${content.substring(start, end).trim()}$suffix';
  }
}

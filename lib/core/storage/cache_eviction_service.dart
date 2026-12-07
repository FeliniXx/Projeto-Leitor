import 'dart:io';

import '../database/daos/books_dao.dart';
import '../database/daos/tts_cache_dao.dart';
import 'file_vault.dart';

/// Disk quota and age-expiration thresholds applied by [CacheEvictionService].
class CacheQuotaPolicy {
  const CacheQuotaPolicy({
    this.maxTtsCacheBytes = 300 * 1024 * 1024,
    this.ttsMaxAge,
    this.maxPdfVaultBytes = 2 * 1024 * 1024 * 1024,
    this.pdfMaxAge,
  });

  /// Maximum total disk footprint allowed for cached TTS audio clips.
  final int maxTtsCacheBytes;

  /// Optional TTL after which unused TTS audio clips are expired.
  final Duration? ttsMaxAge;

  /// Maximum total disk footprint allowed for local PDF binaries before LRU
  /// offloading reclaims space while keeping covers, progress, bookmarks & ink.
  final int maxPdfVaultBytes;

  /// Optional TTL after which unread local PDFs can be auto-offloaded.
  final Duration? pdfMaxAge;
}

/// Summary of reclaimed space and protected items skipped during cache eviction.
class CacheEvictionReport {
  const CacheEvictionReport({
    this.evictedTtsFiles = 0,
    this.evictedTtsBytes = 0,
    this.offloadedBooks = 0,
    this.offloadedPdfBytes = 0,
    this.skippedProtectedBooks = 0,
  });

  final int evictedTtsFiles;
  final int evictedTtsBytes;
  final int offloadedBooks;
  final int offloadedPdfBytes;
  final int skippedProtectedBooks;

  int get totalFreedBytes => evictedTtsBytes + offloadedPdfBytes;
}

/// Enforces LRU quotas and expiration rules across [FileVault] PDFs and
/// `tts_audio_caches` (`.mp3` / `.opus`), never evicting active/protected books.
class CacheEvictionService {
  CacheEvictionService({
    required FileVault fileVault,
    required BooksDao booksDao,
    required TtsCacheDao ttsCacheDao,
    DateTime Function()? clock,
  })  : _fileVault = fileVault,
        _booksDao = booksDao,
        _ttsCacheDao = ttsCacheDao,
        _clock = clock ?? DateTime.now;

  final FileVault _fileVault;
  final BooksDao _booksDao;
  final TtsCacheDao _ttsCacheDao;
  final DateTime Function() _clock;

  /// Applies expiration + LRU quotas to TTS audio clips and vaulted PDFs while
  /// skipping any book in [protectedBookIds] or TTS key in [protectedTtsKeys].
  Future<CacheEvictionReport> enforceQuotas({
    CacheQuotaPolicy policy = const CacheQuotaPolicy(),
    Set<String> protectedBookIds = const {},
    Set<String> protectedTtsKeys = const {},
  }) async {
    final ttsResult = await _evictTts(
      maxBytes: policy.maxTtsCacheBytes,
      maxAge: policy.ttsMaxAge,
      protectedBookIds: protectedBookIds,
      protectedTtsKeys: protectedTtsKeys,
    );
    final pdfResult = await _evictPdfs(
      maxBytes: policy.maxPdfVaultBytes,
      maxAge: policy.pdfMaxAge,
      protectedBookIds: protectedBookIds,
    );

    return CacheEvictionReport(
      evictedTtsFiles: ttsResult.count,
      evictedTtsBytes: ttsResult.bytes,
      offloadedBooks: pdfResult.count,
      offloadedPdfBytes: pdfResult.bytes,
      skippedProtectedBooks: pdfResult.skipped,
    );
  }

  /// Manually clears all non-protected TTS audio cache clips from disk & SQLite.
  Future<CacheEvictionReport> clearTtsCache({
    Set<String> protectedBookIds = const {},
    Set<String> protectedTtsKeys = const {},
  }) async {
    final res = await _evictTts(
      maxBytes: 0,
      maxAge: null,
      protectedBookIds: protectedBookIds,
      protectedTtsKeys: protectedTtsKeys,
    );
    return CacheEvictionReport(
      evictedTtsFiles: res.count,
      evictedTtsBytes: res.bytes,
    );
  }

  /// Manually offloads all non-protected local PDFs while preserving covers,
  /// reading progress, bookmarks, S Pen ink/highlights, and sticky notes.
  Future<CacheEvictionReport> clearOffloadablePdfs({
    Set<String> protectedBookIds = const {},
  }) async {
    final res = await _evictPdfs(
      maxBytes: 0,
      maxAge: null,
      protectedBookIds: protectedBookIds,
    );
    return CacheEvictionReport(
      offloadedBooks: res.count,
      offloadedPdfBytes: res.bytes,
      skippedProtectedBooks: res.skipped,
    );
  }

  Future<({int count, int bytes})> _evictTts({
    required int maxBytes,
    required Duration? maxAge,
    required Set<String> protectedBookIds,
    required Set<String> protectedTtsKeys,
  }) async {
    final rows = await _ttsCacheDao.listLeastRecentlyUsed();
    if (rows.isEmpty) return (count: 0, bytes: 0);

    final nowMs = _clock().millisecondsSinceEpoch;
    final maxAgeMs = maxAge?.inMilliseconds;
    final sizes = <String, int>{};
    var totalBytes = 0;

    for (final row in rows) {
      final size = await _fileVault.getFileSizeBytes(row.localAudioPath);
      sizes[row.cacheKey] = size;
      totalBytes += size;
    }

    var evictedCount = 0;
    var evictedBytes = 0;
    final evictedKeys = <String>{};

    // Pass 1: Expire entries strictly older than ttsMaxAge (unless protected).
    if (maxAgeMs != null) {
      for (final row in rows) {
        if (protectedTtsKeys.contains(row.cacheKey) ||
            protectedBookIds.contains(row.bookId)) {
          continue;
        }
        if (nowMs - row.lastAccessedAt > maxAgeMs) {
          final size = sizes[row.cacheKey] ?? 0;
          await _deleteAudioFile(row.localAudioPath);
          await _ttsCacheDao.deleteByKey(row.cacheKey);
          totalBytes -= size;
          evictedBytes += size;
          evictedCount++;
          evictedKeys.add(row.cacheKey);
        }
      }
    }

    // Pass 2: LRU eviction while total exceeds maxBytes.
    for (final row in rows) {
      if (totalBytes <= maxBytes) break;
      if (evictedKeys.contains(row.cacheKey)) continue;
      if (protectedTtsKeys.contains(row.cacheKey) ||
          protectedBookIds.contains(row.bookId)) {
        continue;
      }
      final size = sizes[row.cacheKey] ?? 0;
      await _deleteAudioFile(row.localAudioPath);
      await _ttsCacheDao.deleteByKey(row.cacheKey);
      totalBytes -= size;
      evictedBytes += size;
      evictedCount++;
    }

    return (count: evictedCount, bytes: evictedBytes);
  }

  Future<({int count, int bytes, int skipped})> _evictPdfs({
    required int maxBytes,
    required Duration? maxAge,
    required Set<String> protectedBookIds,
  }) async {
    final items = await _booksDao.listDownloadedBooksLeastRecentlyRead();
    if (items.isEmpty) return (count: 0, bytes: 0, skipped: 0);

    final nowMs = _clock().millisecondsSinceEpoch;
    final maxAgeMs = maxAge?.inMilliseconds;
    final sizes = <String, int>{};
    var totalBytes = 0;

    for (final item in items) {
      final size = await _fileVault.getFileSizeBytes(item.book.localPdfPath);
      sizes[item.book.id] = size;
      totalBytes += size;
    }

    var offloadedCount = 0;
    var offloadedBytes = 0;
    var skippedProtected = 0;
    final offloadedIds = <String>{};

    // Pass 1: Expire PDFs unread longer than pdfMaxAge (excluding protected).
    if (maxAgeMs != null) {
      for (final item in items) {
        final bookId = item.book.id;
        if (protectedBookIds.contains(bookId)) {
          skippedProtected++;
          continue;
        }
        final lastUsed = item.progress?.lastReadAt ?? item.book.addedAt;
        if (nowMs - lastUsed > maxAgeMs) {
          final freed = await _offloadBookRow(
            bookId: bookId,
            localPath: item.book.localPdfPath,
          );
          final tracked = sizes[bookId] ?? freed;
          totalBytes -= tracked;
          offloadedBytes += freed;
          offloadedCount++;
          offloadedIds.add(bookId);
        }
      }
    }

    // Pass 2: LRU offload while total exceeds maxBytes.
    for (final item in items) {
      if (totalBytes <= maxBytes) break;
      final bookId = item.book.id;
      if (offloadedIds.contains(bookId)) continue;
      if (protectedBookIds.contains(bookId)) {
        if (maxAgeMs == null) {
          skippedProtected++;
        }
        continue;
      }
      final freed = await _offloadBookRow(
        bookId: bookId,
        localPath: item.book.localPdfPath,
      );
      final tracked = sizes[bookId] ?? freed;
      totalBytes -= tracked;
      offloadedBytes += freed;
      offloadedCount++;
    }

    return (
      count: offloadedCount,
      bytes: offloadedBytes,
      skipped: skippedProtected,
    );
  }

  Future<int> _offloadBookRow({
    required String bookId,
    required String? localPath,
  }) async {
    var freed = 0;
    if (localPath != null) {
      freed = await _fileVault.deletePdfByPath(localPath);
    }
    await _booksDao.markBookOffloaded(bookId);
    return freed;
  }

  Future<void> _deleteAudioFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}

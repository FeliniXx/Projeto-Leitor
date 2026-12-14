import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'chapter_progress_calculator.dart';
import 'pdf_toc_extractor.dart';

/// Persistence contract for automatically extracted per-PDF table of contents.
abstract class TocCacheStore {
  Future<ExtractedTocResult?> load(String fileHash);

  Future<void> save(String fileHash, ExtractedTocResult result);

  Future<void> invalidate(String fileHash);
}

/// Atomic per-book JSON TOC cache under `<appSupportDir>/toc_cache/<fileHash>.json`.
class FileTocCacheStore implements TocCacheStore {
  FileTocCacheStore({Future<Directory> Function()? directoryProvider})
      : _directoryProvider =
            directoryProvider ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directoryProvider;

  Future<File> _fileForHash(String fileHash) async {
    final safeHash = fileHash.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final dir = await _directoryProvider();
    return File(p.join(dir.path, 'toc_cache', '$safeHash.json'));
  }

  @override
  Future<ExtractedTocResult?> load(String fileHash) async {
    try {
      final file = await _fileForHash(fileHash);
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return null;

      final source = TocSource.fromStorage(decoded['source'] as String?);
      final rawEntries = decoded['entries'];
      if (rawEntries is! List) return null;

      final entries = <ChapterOutlineEntry>[];
      for (final item in rawEntries) {
        if (item is! Map<String, dynamic>) continue;
        final title = item['title'] as String? ?? '';
        final startPage = (item['startPage'] as num?)?.toInt();
        final depth = (item['depth'] as num?)?.toInt() ?? 0;
        if (title.trim().isNotEmpty && startPage != null && startPage >= 1) {
          entries.add(
            ChapterOutlineEntry(
              title: title,
              startPage: startPage,
              depth: depth,
            ),
          );
        }
      }
      return ExtractedTocResult(
        entries: List<ChapterOutlineEntry>.unmodifiable(entries),
        source: source,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(String fileHash, ExtractedTocResult result) async {
    try {
      final file = await _fileForHash(fileHash);
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      final payload = {
        'v': 1,
        'source': result.source.storageValue,
        'entries': [
          for (final e in result.entries)
            {
              'title': e.title,
              'startPage': e.startPage,
              'depth': e.depth,
            },
        ],
      };
      await tmp.writeAsString(jsonEncode(payload), flush: true);
      if (await file.exists()) {
        await file.delete();
      }
      await tmp.rename(file.path);
    } catch (_) {
      // Cache writes are best-effort and never block opening a book.
    }
  }

  @override
  Future<void> invalidate(String fileHash) async {
    try {
      final file = await _fileForHash(fileHash);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors.
    }
  }
}

/// Deterministic in-memory cache store for unit and widget tests.
class InMemoryTocCacheStore implements TocCacheStore {
  final Map<String, ExtractedTocResult> _cache = {};

  @override
  Future<ExtractedTocResult?> load(String fileHash) async => _cache[fileHash];

  @override
  Future<void> save(String fileHash, ExtractedTocResult result) async {
    _cache[fileHash] = result;
  }

  @override
  Future<void> invalidate(String fileHash) async {
    _cache.remove(fileHash);
  }
}

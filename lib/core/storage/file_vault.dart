import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Raised when downloaded or restored binary bytes fail SHA-256 validation.
class FileIntegrityException implements Exception {
  const FileIntegrityException(this.message);

  final String message;

  @override
  String toString() => 'FileIntegrityException: $message';
}

/// Manages private on-device storage for imported PDFs, cover thumbnails,
/// and offline TTS audio caches.
class FileVault {
  FileVault({Future<Directory> Function()? rootDirectoryProvider})
      : _rootDirectoryProvider =
            rootDirectoryProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _rootDirectoryProvider;

  Future<Directory> _ensureSubdir(String name) async {
    final root = await _rootDirectoryProvider();
    final dir = Directory(p.join(root.path, 'projeto_leitor', name));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Computes a streaming SHA-256 hex digest without loading the entire PDF into RAM.
  Future<String> computeSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  static final RegExp _safeKeyPattern = RegExp(r'^[a-zA-Z0-9_-]{4,128}$');
  static final RegExp _sha256HexPattern = RegExp(r'^[0-9a-fA-F]{64}$');

  /// Validates that [fileKey] contains no path traversal (`..`, `/`, `\`) or
  /// control characters before joining it into on-device vault paths.
  static String assertSafeFileKey(String fileKey) {
    final trimmed = fileKey.trim();
    if (!_safeKeyPattern.hasMatch(trimmed)) {
      throw ArgumentError.value(
        fileKey,
        'fileKey',
        'Chave de arquivo inválida ou insegura.',
      );
    }
    return trimmed;
  }

  /// Copies [sourceFile] into the private `books/` directory keyed by [fileHash]
  /// via a temporary file to prevent partial reads under concurrent imports.
  Future<String> storePdf({
    required File sourceFile,
    required String fileHash,
  }) async {
    final safeHash = assertSafeFileKey(fileHash);
    final booksDir = await _ensureSubdir('books');
    final destFile = File(p.join(booksDir.path, '$safeHash.pdf'));
    if (await destFile.exists()) {
      return destFile.path;
    }

    final tempFile = File(
      p.join(booksDir.path, '$safeHash.${DateTime.now().microsecondsSinceEpoch}.tmp'),
    );
    try {
      await sourceFile.copy(tempFile.path);
      if (await destFile.exists()) {
        await tempFile.delete();
      } else {
        await tempFile.rename(destFile.path);
      }
    } catch (_) {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
      rethrow;
    }
    return destFile.path;
  }

  /// Stores raw PDF [bytes] atomically in the private `books/` directory keyed
  /// by [fileHash], optionally verifying SHA-256 integrity before persisting.
  Future<String> storePdfBytes({
    required Uint8List bytes,
    required String fileHash,
    bool verifySha256 = true,
  }) async {
    final safeHash = assertSafeFileKey(fileHash);
    if (bytes.isEmpty) {
      throw const FileIntegrityException('Arquivo PDF baixado está vazio.');
    }
    if (verifySha256 && _sha256HexPattern.hasMatch(safeHash)) {
      final actual = sha256.convert(bytes).toString().toLowerCase();
      if (actual != safeHash.toLowerCase()) {
        throw const FileIntegrityException(
          'Integridade SHA-256 inválida para o PDF baixado.',
        );
      }
    }

    final booksDir = await _ensureSubdir('books');
    final destFile = File(p.join(booksDir.path, '$safeHash.pdf'));
    if (await destFile.exists()) {
      return destFile.path;
    }

    final tempFile = File(
      p.join(booksDir.path, '$safeHash.${DateTime.now().microsecondsSinceEpoch}.tmp'),
    );
    try {
      await tempFile.writeAsBytes(bytes, flush: true);
      if (await destFile.exists()) {
        await tempFile.delete();
      } else {
        await tempFile.rename(destFile.path);
      }
    } catch (_) {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
      rethrow;
    }
    return destFile.path;
  }

  /// Persists rendered cover PNG bytes keyed by [fileHash] and returns the path.
  Future<String> storeCoverPng({
    required String fileHash,
    required Uint8List pngBytes,
  }) async {
    final safeHash = assertSafeFileKey(fileHash);
    final coversDir = await _ensureSubdir('covers');
    final destFile = File(p.join(coversDir.path, '$safeHash.png'));
    await destFile.writeAsBytes(pngBytes, flush: true);
    return destFile.path;
  }

  /// Returns the target directory for offline TTS audio cache files.
  Future<Directory> getTtsCacheDirectory() => _ensureSubdir('tts_cache');

  /// Deletes a locally stored PDF file at [path] without touching covers or DB
  /// metadata, returning freed bytes (`0` if the file did not exist).
  Future<int> deletePdfByPath(String path) async {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return 0;
    final file = File(trimmed);
    if (!await file.exists()) return 0;
    final size = await file.length();
    await file.delete();
    return size;
  }

  /// Deletes the vaulted PDF identified by [fileHash] while keeping its cover.
  Future<int> deletePdfByHash(String fileHash) async {
    final safeHash = assertSafeFileKey(fileHash);
    final booksDir = await _ensureSubdir('books');
    return deletePdfByPath(p.join(booksDir.path, '$safeHash.pdf'));
  }

  /// Returns the disk size of [path] in bytes, or `0` if absent.
  Future<int> getFileSizeBytes(String? path) async {
    if (path == null || path.trim().isEmpty) return 0;
    final file = File(path);
    if (!await file.exists()) return 0;
    return file.length();
  }

  /// Sums total disk bytes occupied by files in the `books/` vault directory.
  Future<int> totalBooksDiskBytes() => _sumSubdirBytes('books');

  /// Sums total disk bytes occupied by files in `tts_cache/`.
  Future<int> totalTtsCacheDiskBytes() => _sumSubdirBytes('tts_cache');

  Future<int> _sumSubdirBytes(String subdirName) async {
    final dir = await _ensureSubdir(subdirName);
    var total = 0;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }
}

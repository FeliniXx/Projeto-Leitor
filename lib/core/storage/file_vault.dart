import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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
}

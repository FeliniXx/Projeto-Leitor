import 'dart:typed_data';

enum CloudProviderType {
  googleDrive('gdrive', 'Google Drive', 'Pasta oculta AppData'),
  oneDrive('onedrive', 'OneDrive', 'Pasta do aplicativo Approot'),
  dropbox('dropbox', 'Dropbox', 'App Folder dedicado');

  const CloudProviderType(this.id, this.label, this.storageScopeLabel);

  final String id;
  final String label;
  final String storageScopeLabel;

  static CloudProviderType? fromId(String? id) {
    for (final t in CloudProviderType.values) {
      if (t.id == id) return t;
    }
    return null;
  }
}

class CloudFileMetadata {
  const CloudFileMetadata({
    required this.id,
    required this.name,
    this.modifiedAtMs = 0,
    this.sizeBytes = 0,
    this.contentHash,
  });

  final String id;
  final String name;
  final int modifiedAtMs;
  final int sizeBytes;
  final String? contentHash;
}

class CloudStorageException implements Exception {
  const CloudStorageException(
    this.message, {
    this.statusCode,
    this.isRetryable = false,
    this.isAuthError = false,
  });

  final String message;
  final int? statusCode;
  final bool isRetryable;
  final bool isAuthError;

  @override
  String toString() => 'CloudStorageException($statusCode): $message';
}

/// Validates and normalizes remote cloud paths against path traversal (`..`),
/// null bytes, backslashes, and control characters before sending to any API.
class CloudPathSanitizer {
  const CloudPathSanitizer._();

  static final RegExp _unsafeChars = RegExp(r'[\x00-\x1F\x7F\\<>:"|?*]');

  static String sanitizeRelativePath(String raw) {
    final trimmed = raw.trim().replaceFirst(RegExp(r'^/+'), '');
    if (trimmed.isEmpty || _unsafeChars.hasMatch(trimmed)) {
      throw ArgumentError.value(raw, 'remoteName', 'Nome de arquivo remoto inseguro.');
    }
    final segments = trimmed.split('/');
    for (final seg in segments) {
      if (seg.isEmpty || seg == '.' || seg == '..') {
        throw ArgumentError.value(
          raw,
          'remoteName',
          'Path traversal detectado em caminho remoto.',
        );
      }
    }
    return segments.join('/');
  }

  static String sanitizeDeviceId(String raw) {
    final clean = raw.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return clean.isEmpty ? 'device' : clean.substring(0, clean.length > 48 ? 48 : clean.length);
  }
}

/// Unified abstraction across Google Drive (`AppData`), OneDrive (`Approot`),
/// and Dropbox (`App Folder`).
abstract class CloudStorageProvider {
  CloudProviderType get type;

  Future<List<CloudFileMetadata>> listAppFiles({String? prefix});

  Future<Uint8List?> downloadFile(String remoteNameOrId);

  Future<CloudFileMetadata> uploadFile({
    required String remoteName,
    required Uint8List bytes,
    String contentType = 'application/json',
  });

  Future<void> deleteFile(String remoteNameOrId);
}

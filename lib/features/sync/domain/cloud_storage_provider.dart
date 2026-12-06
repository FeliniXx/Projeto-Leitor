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

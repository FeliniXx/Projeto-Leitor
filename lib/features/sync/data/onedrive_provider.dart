import 'dart:convert';
import 'dart:typed_data';

import '../domain/cloud_storage_provider.dart';
import 'cloud_http_client.dart';

/// Microsoft OneDrive (Graph API v1.0) connector scoped to `special/approot`.
class OneDriveProvider implements CloudStorageProvider {
  OneDriveProvider({required AuthorizedCloudHttpClient httpClient})
      : _http = httpClient;

  final AuthorizedCloudHttpClient _http;

  @override
  CloudProviderType get type => CloudProviderType.oneDrive;

  String _encodeRelativePath(String remoteName) =>
      CloudPathSanitizer.sanitizeRelativePath(remoteName);

  @override
  Future<List<CloudFileMetadata>> listAppFiles({String? prefix}) async {
    final cleanPrefix = prefix?.replaceFirst(RegExp(r'^/+'), '') ?? '';
    final folderPath = cleanPrefix.endsWith('/')
        ? cleanPrefix.substring(0, cleanPrefix.length - 1)
        : '';

    final uri = folderPath.isEmpty
        ? Uri.https(
            'graph.microsoft.com',
            '/v1.0/me/drive/special/approot/children',
          )
        : Uri.https(
            'graph.microsoft.com',
            '/v1.0/me/drive/special/approot:/$folderPath:/children',
          );

    final resp = await _http.send(method: 'GET', uri: uri);
    if (resp.statusCode == 404) return const [];
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'OneDrive list failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }

    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    final values = (decoded['value'] as List?) ?? const [];
    return values.map((raw) {
      final item = raw as Map<String, dynamic>;
      final name = item['name'] as String;
      final fullName = folderPath.isEmpty ? name : '$folderPath/$name';
      final modifiedIso = item['lastModifiedDateTime'] as String?;
      return CloudFileMetadata(
        id: item['id'] as String,
        name: fullName,
        modifiedAtMs: modifiedIso != null
            ? (DateTime.tryParse(modifiedIso)?.millisecondsSinceEpoch ?? 0)
            : 0,
        sizeBytes: (item['size'] as num?)?.toInt() ?? 0,
      );
    }).where((f) => cleanPrefix.isEmpty || f.name.startsWith(cleanPrefix)).toList();
  }

  @override
  Future<Uint8List?> downloadFile(String remoteNameOrId) async {
    final path = _encodeRelativePath(remoteNameOrId);
    final uri = Uri.https(
      'graph.microsoft.com',
      '/v1.0/me/drive/special/approot:/$path:/content',
    );
    final resp = await _http.send(method: 'GET', uri: uri);
    if (resp.statusCode == 404) return null;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'OneDrive download failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }
    return resp.bodyBytes;
  }

  @override
  Future<CloudFileMetadata> uploadFile({
    required String remoteName,
    required Uint8List bytes,
    String contentType = 'application/json',
  }) async {
    final path = _encodeRelativePath(remoteName);
    final uri = Uri.https(
      'graph.microsoft.com',
      '/v1.0/me/drive/special/approot:/$path:/content',
    );
    final resp = await _http.send(
      method: 'PUT',
      uri: uri,
      headers: {'Content-Type': contentType},
      body: bytes,
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'OneDrive upload failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }
    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return CloudFileMetadata(
      id: (decoded['id'] as String?) ?? path,
      name: path,
      sizeBytes: bytes.length,
    );
  }

  @override
  Future<void> deleteFile(String remoteNameOrId) async {
    final path = _encodeRelativePath(remoteNameOrId);
    final uri = Uri.https(
      'graph.microsoft.com',
      '/v1.0/me/drive/special/approot:/$path:',
    );
    final resp = await _http.send(method: 'DELETE', uri: uri);
    if (resp.statusCode != 404 &&
        (resp.statusCode < 200 || resp.statusCode >= 300)) {
      throw CloudStorageException(
        'OneDrive delete failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }
  }
}

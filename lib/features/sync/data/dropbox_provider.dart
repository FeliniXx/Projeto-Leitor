import 'dart:convert';
import 'dart:typed_data';

import '../domain/cloud_storage_provider.dart';
import 'cloud_http_client.dart';

/// Dropbox API v2 connector scoped to the application's dedicated `App Folder`.
class DropboxProvider implements CloudStorageProvider {
  DropboxProvider({required AuthorizedCloudHttpClient httpClient})
      : _http = httpClient;

  final AuthorizedCloudHttpClient _http;

  @override
  CloudProviderType get type => CloudProviderType.dropbox;

  String _dropboxPath(String remoteName) {
    final clean = remoteName.replaceFirst(RegExp(r'^/+'), '');
    return clean.isEmpty ? '' : '/$clean';
  }

  @override
  Future<List<CloudFileMetadata>> listAppFiles({String? prefix}) async {
    final cleanPrefix = prefix?.replaceFirst(RegExp(r'^/+'), '') ?? '';
    final folder = cleanPrefix.endsWith('/')
        ? '/${cleanPrefix.substring(0, cleanPrefix.length - 1)}'
        : '';

    final uri = Uri.https('api.dropboxapi.com', '/2/files/list_folder');
    final resp = await _http.send(
      method: 'POST',
      uri: uri,
      headers: {'Content-Type': 'application/json'},
      body: Uint8List.fromList(
        utf8.encode(jsonEncode({'path': folder, 'recursive': true})),
      ),
    );
    if (resp.statusCode == 409) return const []; // path/not_found on fresh App Folder
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'Dropbox list_folder failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }

    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    final entries = (decoded['entries'] as List?) ?? const [];
    final results = <CloudFileMetadata>[];
    for (final raw in entries) {
      final entry = raw as Map<String, dynamic>;
      if (entry['.tag'] != 'file') continue;
      final pathDisplay =
          ((entry['path_display'] as String?) ?? (entry['name'] as String))
              .replaceFirst(RegExp(r'^/+'), '');
      if (cleanPrefix.isNotEmpty && !pathDisplay.startsWith(cleanPrefix)) {
        continue;
      }
      final modifiedIso = entry['server_modified'] as String?;
      results.add(
        CloudFileMetadata(
          id: (entry['id'] as String?) ?? pathDisplay,
          name: pathDisplay,
          modifiedAtMs: modifiedIso != null
              ? (DateTime.tryParse(modifiedIso)?.millisecondsSinceEpoch ?? 0)
              : 0,
          sizeBytes: (entry['size'] as num?)?.toInt() ?? 0,
          contentHash: entry['content_hash'] as String?,
        ),
      );
    }
    return results;
  }

  @override
  Future<Uint8List?> downloadFile(String remoteNameOrId) async {
    final uri = Uri.https('content.dropboxapi.com', '/2/files/download');
    final resp = await _http.send(
      method: 'POST',
      uri: uri,
      headers: {
        'Dropbox-API-Arg': jsonEncode({'path': _dropboxPath(remoteNameOrId)}),
      },
    );
    if (resp.statusCode == 409) return null;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'Dropbox download failed (${resp.statusCode}).',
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
    final path = _dropboxPath(remoteName);
    final uri = Uri.https('content.dropboxapi.com', '/2/files/upload');
    final resp = await _http.send(
      method: 'POST',
      uri: uri,
      headers: {
        'Content-Type': 'application/octet-stream',
        'Dropbox-API-Arg': jsonEncode({
          'path': path,
          'mode': 'overwrite',
          'autorename': false,
          'mute': true,
        }),
      },
      body: bytes,
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'Dropbox upload failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }
    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return CloudFileMetadata(
      id: (decoded['id'] as String?) ?? path,
      name: remoteName.replaceFirst(RegExp(r'^/+'), ''),
      sizeBytes: bytes.length,
      contentHash: decoded['content_hash'] as String?,
    );
  }

  @override
  Future<void> deleteFile(String remoteNameOrId) async {
    final uri = Uri.https('api.dropboxapi.com', '/2/files/delete_v2');
    final resp = await _http.send(
      method: 'POST',
      uri: uri,
      headers: {'Content-Type': 'application/json'},
      body: Uint8List.fromList(
        utf8.encode(jsonEncode({'path': _dropboxPath(remoteNameOrId)})),
      ),
    );
    if (resp.statusCode != 409 &&
        (resp.statusCode < 200 || resp.statusCode >= 300)) {
      throw CloudStorageException(
        'Dropbox delete failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }
  }
}

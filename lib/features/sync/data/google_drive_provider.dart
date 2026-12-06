import 'dart:convert';
import 'dart:typed_data';

import '../domain/cloud_storage_provider.dart';
import 'cloud_http_client.dart';

/// Google Drive REST v3 connector scoped exclusively to the hidden `appDataFolder`.
class GoogleDriveProvider implements CloudStorageProvider {
  GoogleDriveProvider({required AuthorizedCloudHttpClient httpClient})
      : _http = httpClient;

  final AuthorizedCloudHttpClient _http;

  @override
  CloudProviderType get type => CloudProviderType.googleDrive;

  @override
  Future<List<CloudFileMetadata>> listAppFiles({String? prefix}) async {
    final qParts = <String>['trashed = false'];
    if (prefix != null && prefix.isNotEmpty) {
      final escaped = prefix.replaceAll("'", r"\'");
      qParts.add("name contains '$escaped'");
    }
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'spaces': 'appDataFolder',
      'fields': 'files(id,name,modifiedTime,size,md5Checksum)',
      'q': qParts.join(' and '),
      'pageSize': '200',
    });

    final resp = await _http.send(method: 'GET', uri: uri);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'Google Drive list failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }

    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    final files = (decoded['files'] as List?) ?? const [];
    return files.map((raw) {
      final f = raw as Map<String, dynamic>;
      final modifiedIso = f['modifiedTime'] as String?;
      return CloudFileMetadata(
        id: f['id'] as String,
        name: f['name'] as String,
        modifiedAtMs: modifiedIso != null
            ? (DateTime.tryParse(modifiedIso)?.millisecondsSinceEpoch ?? 0)
            : 0,
        sizeBytes: int.tryParse((f['size'] ?? '0').toString()) ?? 0,
        contentHash: f['md5Checksum'] as String?,
      );
    }).where((f) => prefix == null || f.name.startsWith(prefix)).toList();
  }

  @override
  Future<Uint8List?> downloadFile(String remoteNameOrId) async {
    final fileId = await _resolveFileId(remoteNameOrId);
    if (fileId == null) return null;

    final uri = Uri.https(
      'www.googleapis.com',
      '/drive/v3/files/$fileId',
      {'alt': 'media'},
    );
    final resp = await _http.send(method: 'GET', uri: uri);
    if (resp.statusCode == 404) return null;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'Google Drive download failed (${resp.statusCode}).',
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
    final safeRemoteName = CloudPathSanitizer.sanitizeRelativePath(remoteName);
    final existingId = await _findIdByName(safeRemoteName);
    const boundary = 'projeto_leitor_boundary_7f9a';

    final metadataJson = jsonEncode({
      'name': safeRemoteName,
      if (existingId == null) 'parents': ['appDataFolder'],
    });

    final bodyBuilder = BytesBuilder(copy: false)
      ..add(utf8.encode('--$boundary\r\n'))
      ..add(utf8.encode('Content-Type: application/json; charset=UTF-8\r\n\r\n'))
      ..add(utf8.encode(metadataJson))
      ..add(utf8.encode('\r\n--$boundary\r\n'))
      ..add(utf8.encode('Content-Type: $contentType\r\n\r\n'))
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));

    final uri = existingId == null
        ? Uri.https(
            'www.googleapis.com',
            '/upload/drive/v3/files',
            {'uploadType': 'multipart', 'fields': 'id,name,size,modifiedTime'},
          )
        : Uri.https(
            'www.googleapis.com',
            '/upload/drive/v3/files/$existingId',
            {'uploadType': 'multipart', 'fields': 'id,name,size,modifiedTime'},
          );

    final resp = await _http.send(
      method: existingId == null ? 'POST' : 'PATCH',
      uri: uri,
      headers: {'Content-Type': 'multipart/related; boundary=$boundary'},
      body: bodyBuilder.takeBytes(),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw CloudStorageException(
        'Google Drive upload failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }
    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return CloudFileMetadata(
      id: (decoded['id'] as String?) ?? existingId ?? remoteName,
      name: (decoded['name'] as String?) ?? remoteName,
      sizeBytes: bytes.length,
    );
  }

  @override
  Future<void> deleteFile(String remoteNameOrId) async {
    final fileId = await _resolveFileId(remoteNameOrId);
    if (fileId == null) return;
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files/$fileId');
    final resp = await _http.send(method: 'DELETE', uri: uri);
    if (resp.statusCode != 404 &&
        (resp.statusCode < 200 || resp.statusCode >= 300)) {
      throw CloudStorageException(
        'Google Drive delete failed (${resp.statusCode}).',
        statusCode: resp.statusCode,
      );
    }
  }

  Future<String?> _findIdByName(String name) async {
    final files = await listAppFiles(prefix: name);
    for (final f in files) {
      if (f.name == name) return f.id;
    }
    return null;
  }

  Future<String?> _resolveFileId(String remoteNameOrId) async {
    if (!remoteNameOrId.contains('/') && !remoteNameOrId.contains('.')) {
      return remoteNameOrId;
    }
    return _findIdByName(remoteNameOrId);
  }
}

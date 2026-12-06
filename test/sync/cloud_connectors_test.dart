import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/network/oauth2_pkce_client.dart';
import 'package:projeto_leitor/core/network/secure_token_store.dart';
import 'package:projeto_leitor/features/sync/data/cloud_http_client.dart';
import 'package:projeto_leitor/features/sync/data/dropbox_provider.dart';
import 'package:projeto_leitor/features/sync/data/google_drive_provider.dart';
import 'package:projeto_leitor/features/sync/data/onedrive_provider.dart';

class _RecordingCloudTransport implements CloudHttpTransport {
  final List<({String method, Uri uri, Map<String, String> headers})> requests =
      [];
  late CloudHttpResponse Function(String method, Uri uri) responder;

  @override
  Future<CloudHttpResponse> send({
    required String method,
    required Uri uri,
    Map<String, String> headers = const {},
    Uint8List? body,
  }) async {
    requests.add((method: method, uri: uri, headers: headers));
    return responder(method, uri);
  }
}

Future<AuthorizedCloudHttpClient> _buildClient(
  OAuth2ProviderConfig config,
  CloudHttpTransport transport,
) async {
  final store = InMemorySecureTokenStore();
  await store.write(
    config.providerId,
    OAuthTokenSet(
      accessToken: 'valid-token',
      refreshToken: 'refresh-token',
      expiresAtEpochMs:
          DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch,
    ),
  );
  return AuthorizedCloudHttpClient(
    oauthClient: OAuth2PkceClient(tokenStore: store),
    config: config,
    transport: transport,
  );
}

void main() {
  test('GoogleDriveProvider targets appDataFolder for list, upload and download',
      () async {
    final transport = _RecordingCloudTransport()
      ..responder = (method, uri) {
        if (method == 'GET' && uri.path == '/drive/v3/files') {
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(
              utf8.encode(
                jsonEncode({
                  'files': [
                    {
                      'id': 'f-1',
                      'name': 'deltas/a.sync.json',
                      'size': '12',
                    },
                  ],
                }),
              ),
            ),
          );
        }
        if (method == 'POST' && uri.path == '/upload/drive/v3/files') {
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(
              utf8.encode(jsonEncode({'id': 'f-2', 'name': 'deltas/b.sync.json'})),
            ),
          );
        }
        return CloudHttpResponse(
          statusCode: 200,
          bodyBytes: Uint8List.fromList(utf8.encode('{"v":1}')),
        );
      };

    final provider = GoogleDriveProvider(
      httpClient: await _buildClient(
        OAuth2ProviderConfig.googleDrive(clientId: 'g-id'),
        transport,
      ),
    );

    final files = await provider.listAppFiles(prefix: 'deltas/');
    expect(files, hasLength(1));
    expect(transport.requests.first.uri.queryParameters['spaces'], 'appDataFolder');

    final uploaded = await provider.uploadFile(
      remoteName: 'deltas/b.sync.json',
      bytes: Uint8List.fromList(utf8.encode('{"v":1}')),
    );
    expect(uploaded.id, 'f-2');

    final bytes = await provider.downloadFile('deltas/a.sync.json');
    expect(utf8.decode(bytes!), '{"v":1}');
  });

  test('OneDriveProvider targets Graph special/approot endpoints', () async {
    final transport = _RecordingCloudTransport()
      ..responder = (method, uri) {
        if (method == 'GET' && uri.path.endsWith('/children')) {
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(
              utf8.encode(
                jsonEncode({
                  'value': [
                    {'id': 'od-1', 'name': 'd1.sync.json', 'size': 10},
                  ],
                }),
              ),
            ),
          );
        }
        if (method == 'PUT') {
          return CloudHttpResponse(
            statusCode: 201,
            bodyBytes: Uint8List.fromList(
              utf8.encode(jsonEncode({'id': 'od-2'})),
            ),
          );
        }
        return CloudHttpResponse(
          statusCode: 200,
          bodyBytes: Uint8List.fromList(utf8.encode('hello')),
        );
      };

    final provider = OneDriveProvider(
      httpClient: await _buildClient(
        OAuth2ProviderConfig.oneDrive(clientId: 'od-id'),
        transport,
      ),
    );

    final files = await provider.listAppFiles(prefix: 'deltas/');
    expect(files.single.name, 'deltas/d1.sync.json');
    expect(
      transport.requests.first.uri.path,
      contains('/special/approot:/deltas:/children'),
    );

    await provider.uploadFile(
      remoteName: 'deltas/d2.sync.json',
      bytes: Uint8List.fromList(utf8.encode('payload')),
    );
    final dl = await provider.downloadFile('deltas/d2.sync.json');
    expect(utf8.decode(dl!), 'hello');
  });

  test('DropboxProvider targets API v2 list_folder, upload and download',
      () async {
    final transport = _RecordingCloudTransport()
      ..responder = (method, uri) {
        if (uri.path == '/2/files/list_folder') {
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(
              utf8.encode(
                jsonEncode({
                  'entries': [
                    {
                      '.tag': 'file',
                      'id': 'dbx-1',
                      'name': 'd1.sync.json',
                      'path_display': '/deltas/d1.sync.json',
                      'size': 20,
                    },
                  ],
                }),
              ),
            ),
          );
        }
        if (uri.path == '/2/files/upload') {
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(
              utf8.encode(jsonEncode({'id': 'dbx-2'})),
            ),
          );
        }
        return CloudHttpResponse(
          statusCode: 200,
          bodyBytes: Uint8List.fromList(utf8.encode('dbx-data')),
        );
      };

    final provider = DropboxProvider(
      httpClient: await _buildClient(
        OAuth2ProviderConfig.dropbox(clientId: 'dbx-id'),
        transport,
      ),
    );

    final files = await provider.listAppFiles(prefix: 'deltas/');
    expect(files.single.name, 'deltas/d1.sync.json');
    final up = await provider.uploadFile(
      remoteName: 'deltas/d2.sync.json',
      bytes: Uint8List.fromList(utf8.encode('dbx-data')),
    );
    expect(up.id, 'dbx-2');
    final dl = await provider.downloadFile('deltas/d2.sync.json');
    expect(utf8.decode(dl!), 'dbx-data');
  });
}

import 'dart:io';
import 'dart:typed_data';

import '../../../core/network/oauth2_pkce_client.dart';
import '../domain/cloud_storage_provider.dart';

class CloudHttpResponse {
  const CloudHttpResponse({
    required this.statusCode,
    required this.bodyBytes,
    this.headers = const {},
  });

  final int statusCode;
  final Uint8List bodyBytes;
  final Map<String, String> headers;
}

abstract class CloudHttpTransport {
  Future<CloudHttpResponse> send({
    required String method,
    required Uri uri,
    Map<String, String> headers = const {},
    Uint8List? body,
  });
}

class DartIoCloudHttpTransport implements CloudHttpTransport {
  DartIoCloudHttpTransport({this.timeout = const Duration(seconds: 30)});

  final Duration timeout;

  @override
  Future<CloudHttpResponse> send({
    required String method,
    required Uri uri,
    Map<String, String> headers = const {},
    Uint8List? body,
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client.openUrl(method, uri).timeout(timeout);
      headers.forEach(req.headers.set);
      if (body != null && body.isNotEmpty) {
        req.add(body);
      }
      final resp = await req.close().timeout(timeout);
      final bytes = await resp.fold<BytesBuilder>(
        BytesBuilder(copy: false),
        (b, chunk) => b..add(chunk),
      );
      final respHeaders = <String, String>{};
      resp.headers.forEach((k, v) {
        if (v.isNotEmpty) respHeaders[k.toLowerCase()] = v.first;
      });
      return CloudHttpResponse(
        statusCode: resp.statusCode,
        bodyBytes: bytes.takeBytes(),
        headers: respHeaders,
      );
    } on SocketException catch (e) {
      throw CloudStorageException(
        'Sem conexão de rede: ${e.message}',
        isRetryable: true,
      );
    } on HttpException catch (e) {
      throw CloudStorageException(
        'Erro HTTP: ${e.message}',
        isRetryable: true,
      );
    } finally {
      client.close(force: true);
    }
  }
}

/// Authenticated HTTP client that injects `Authorization: Bearer <token>` and
/// automatically refreshes once on HTTP 401 without logging out the user.
class AuthorizedCloudHttpClient {
  AuthorizedCloudHttpClient({
    required OAuth2PkceClient oauthClient,
    required OAuth2ProviderConfig config,
    CloudHttpTransport? transport,
  })  : _oauthClient = oauthClient,
        _config = config,
        _transport = transport ?? DartIoCloudHttpTransport();

  final OAuth2PkceClient _oauthClient;
  final OAuth2ProviderConfig _config;
  final CloudHttpTransport _transport;

  Future<CloudHttpResponse> send({
    required String method,
    required Uri uri,
    Map<String, String> headers = const {},
    Uint8List? body,
  }) async {
    var token = await _acquireToken(forceRefresh: false);
    var resp = await _transport.send(
      method: method,
      uri: uri,
      headers: {...headers, HttpHeaders.authorizationHeader: 'Bearer $token'},
      body: body,
    );

    if (resp.statusCode == 401) {
      token = await _acquireToken(forceRefresh: true);
      resp = await _transport.send(
        method: method,
        uri: uri,
        headers: {...headers, HttpHeaders.authorizationHeader: 'Bearer $token'},
        body: body,
      );
    }

    if (resp.statusCode == 401) {
      throw const CloudStorageException(
        'Token recusado após renovação automática.',
        statusCode: 401,
        isAuthError: true,
      );
    }
    if (resp.statusCode == 429 || resp.statusCode >= 500) {
      throw CloudStorageException(
        'Serviço em nuvem temporariamente indisponível (HTTP ${resp.statusCode}).',
        statusCode: resp.statusCode,
        isRetryable: true,
      );
    }
    return resp;
  }

  Future<String> _acquireToken({required bool forceRefresh}) async {
    try {
      return await _oauthClient.getValidAccessToken(
        _config,
        forceRefresh: forceRefresh,
      );
    } on OAuthReauthRequiredException catch (e) {
      throw CloudStorageException(
        e.message,
        statusCode: 401,
        isAuthError: true,
      );
    } on OAuthTransientException catch (e) {
      throw CloudStorageException(
        e.message,
        statusCode: e.statusCode,
        isRetryable: true,
      );
    }
  }
}

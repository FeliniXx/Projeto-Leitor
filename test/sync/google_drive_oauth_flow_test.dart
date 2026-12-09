import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/network/network_probe.dart';
import 'package:projeto_leitor/core/network/oauth2_pkce_client.dart';
import 'package:projeto_leitor/core/network/oauth_browser_launcher.dart';
import 'package:projeto_leitor/core/network/secure_token_store.dart';
import 'package:projeto_leitor/core/storage/device_id_store.dart';
import 'package:projeto_leitor/features/settings/domain/app_settings.dart';
import 'package:projeto_leitor/features/sync/application/sync_engine.dart';
import 'package:projeto_leitor/features/sync/data/cloud_http_client.dart';
import 'package:projeto_leitor/features/sync/data/google_drive_provider.dart';
import 'package:projeto_leitor/features/sync/domain/cloud_oauth_config.dart';
import 'package:projeto_leitor/features/sync/domain/cloud_storage_provider.dart';
import 'package:projeto_leitor/features/sync/presentation/cloud_sync_screen.dart';

class _FakeBrowserLauncher implements OAuthBrowserLauncher {
  _FakeBrowserLauncher(this.handler);

  final Future<Uri> Function(Uri authUrl, String callbackScheme) handler;
  final List<({Uri url, String scheme})> calls = [];

  @override
  Future<Uri> authorize({
    required Uri authorizationUrl,
    required String callbackScheme,
  }) {
    calls.add((url: authorizationUrl, scheme: callbackScheme));
    return handler(authorizationUrl, callbackScheme);
  }
}

class _FakeOAuthTransport implements OAuthHttpTransport {
  final List<({Uri uri, Map<String, String> fields})> calls = [];
  OAuthHttpResponse Function(Uri uri, Map<String, String> fields)? handler;

  @override
  Future<OAuthHttpResponse> postForm(
    Uri uri,
    Map<String, String> fields,
  ) async {
    calls.add((uri: uri, fields: fields));
    return handler!(uri, fields);
  }
}

class _FakeCloudHttpTransport implements CloudHttpTransport {
  final List<({String method, Uri uri, String? authHeader, Uint8List? body})>
      requests = [];
  CloudHttpResponse Function(String method, Uri uri, Uint8List? body)?
      handler;

  @override
  Future<CloudHttpResponse> send({
    required String method,
    required Uri uri,
    Map<String, String> headers = const {},
    Uint8List? body,
  }) async {
    requests.add((
      method: method,
      uri: uri,
      authHeader: headers['authorization'],
      body: body,
    ));
    return handler?.call(method, uri, body) ??
        CloudHttpResponse(statusCode: 200, bodyBytes: Uint8List(0));
  }
}

class _MutableMeteredChecker implements NetworkMeteredChecker {
  _MutableMeteredChecker({this.unmetered = true});

  bool unmetered;

  @override
  Future<bool> isUnmeteredOrWifi() async => unmetered;
}

Future<void> _teardownDriftWidget(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 25)),
  );
  await db.close();
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxAttempts = 25,
}) async {
  for (var i = 0; i < maxAttempts; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    if (finder.evaluate().isNotEmpty) return;
  }
}

void main() {
  group('Nível 11 — Google Drive OAuth2 PKCE + Sync Policy', () {
    test(
        'authenticateInteractive executes PKCE S256 redirect, stores tokens and feeds GoogleDriveProvider',
        () async {
      final tokenStore = InMemorySecureTokenStore();
      final oauthTransport = _FakeOAuthTransport()
        ..handler = (uri, fields) {
          expect(uri.toString(), 'https://oauth2.googleapis.com/token');
          expect(fields['grant_type'], 'authorization_code');
          expect(fields['code'], 'auth-code-99');
          expect(fields['redirect_uri'], 'com.projetoleitor.app:/oauth2redirect');
          expect(fields['code_verifier'], isNotEmpty);
          return OAuthHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'access_token': 'gdrive-access-1',
              'refresh_token': 'gdrive-refresh-1',
              'expires_in': 3600,
            }),
          );
        };

      final launcher = _FakeBrowserLauncher((authUrl, scheme) async {
        expect(scheme, 'com.projetoleitor.app');
        expect(
          authUrl.queryParameters['scope'],
          'https://www.googleapis.com/auth/drive.appdata',
        );
        expect(authUrl.queryParameters['code_challenge_method'], 'S256');
        final returnedState = authUrl.queryParameters['state']!;
        return Uri.parse(
          'com.projetoleitor.app:/oauth2redirect?code=auth-code-99&state=$returnedState',
        );
      });

      final client = OAuth2PkceClient(
        tokenStore: tokenStore,
        transport: oauthTransport,
      );
      final config = OAuth2ProviderConfig.googleDrive(clientId: 'cli-gdrive');

      final tokens = await client.authenticateInteractive(
        config: config,
        launcher: launcher,
      );
      expect(tokens.accessToken, 'gdrive-access-1');
      expect(await client.isConnected('gdrive'), isTrue);

      final cloudTransport = _FakeCloudHttpTransport()
        ..handler = (method, uri, _) {
          expect(uri.queryParameters['spaces'], 'appDataFolder');
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(utf8.encode('{"files":[]}')),
          );
        };
      final drive = GoogleDriveProvider(
        httpClient: AuthorizedCloudHttpClient(
          oauthClient: client,
          config: config,
          transport: cloudTransport,
        ),
      );
      expect(await drive.listAppFiles(), isEmpty);
      expect(
        cloudTransport.requests.single.authHeader,
        'Bearer gdrive-access-1',
      );
    });

    test(
        'authenticateInteractive rejects CSRF state mismatch and maps access_denied to cancellation',
        () async {
      final tokenStore = InMemorySecureTokenStore();
      final oauthTransport = _FakeOAuthTransport();
      final client = OAuth2PkceClient(
        tokenStore: tokenStore,
        transport: oauthTransport,
      );
      final config = OAuth2ProviderConfig.googleDrive(clientId: 'cli-gdrive');

      final badStateLauncher = _FakeBrowserLauncher((authUrl, _) async {
        return Uri.parse(
          'com.projetoleitor.app:/oauth2redirect?code=ok&state=forged-state',
        );
      });
      await expectLater(
        client.authenticateInteractive(
          config: config,
          launcher: badStateLauncher,
          state: 'expected-state-123456',
        ),
        throwsA(isA<OAuthBrowserException>()),
      );
      expect(oauthTransport.calls, isEmpty);
      expect(await client.isConnected('gdrive'), isFalse);

      final deniedLauncher = _FakeBrowserLauncher((authUrl, _) async {
        return Uri.parse(
          'com.projetoleitor.app:/oauth2redirect?error=access_denied',
        );
      });
      await expectLater(
        client.authenticateInteractive(
          config: config,
          launcher: deniedLauncher,
        ),
        throwsA(isA<OAuthBrowserCancelledException>()),
      );
    });

    test(
        'SyncEngine.runAutoSync respects autoSyncEnabled and autoSyncOnWifiOnly before touching network',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-wifi-1',
          title: 'Livro Teste Wi-Fi',
          fileHash: 'sha256-wifi-1',
          spineColorHex: '#335577',
          pageCount: const Value(10),
          addedAt: 1000,
          updatedAt: 1000,
        ),
      );

      final cloudTransport = _FakeCloudHttpTransport()
        ..handler = (method, uri, _) {
          if (method == 'GET' && uri.path == '/drive/v3/files') {
            return CloudHttpResponse(
              statusCode: 200,
              bodyBytes: Uint8List.fromList(utf8.encode('{"files":[]}')),
            );
          }
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(
              utf8.encode(jsonEncode({'id': 'drv-1', 'name': 'delta.json'})),
            ),
          );
        };

      final tokenStore = InMemorySecureTokenStore();
      final config = OAuth2ProviderConfig.googleDrive(clientId: 'cli-gdrive');
      await tokenStore.write(
        config.providerId,
        OAuthTokenSet(
          accessToken: 'tok-wifi',
          expiresAtEpochMs:
              DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch,
        ),
      );

      final drive = GoogleDriveProvider(
        httpClient: AuthorizedCloudHttpClient(
          oauthClient: OAuth2PkceClient(tokenStore: tokenStore),
          config: config,
          transport: cloudTransport,
        ),
      );

      var autoSync = false;
      const wifiOnly = true;
      var isWifi = false;

      final engine = SyncEngine(
        syncDao: db.syncDao,
        deviceId: 'tablet-s-pen',
        providerResolver: () => drive,
        isOnline: () async => true,
        isUnmeteredConnection: () async => isWifi,
        isAutoSyncEnabled: () => autoSync,
        isWifiOnlyEnabled: () => wifiOnly,
      );
      addTearDown(engine.dispose);

      // 1. autoSyncEnabled = false -> no-op.
      final disabledState = await engine.runAutoSync();
      expect(disabledState.status, SyncStatus.idle);
      expect(cloudTransport.requests, isEmpty);

      // 2. autoSyncEnabled = true + metered network -> waitingForWifi, zero HTTP calls.
      autoSync = true;
      final waitingState = await engine.runAutoSync();
      expect(waitingState.status, SyncStatus.waitingForWifi);
      expect(cloudTransport.requests, isEmpty);
      expect(await db.syncDao.getPendingCloudEntries(), isNotEmpty);

      // 3. Wi-Fi restored -> pushes delta to Google Drive appDataFolder.
      isWifi = true;
      final syncedState = await engine.runAutoSync();
      expect(syncedState.status, SyncStatus.synced);
      expect(syncedState.lastPushedCount, greaterThan(0));
      expect(cloudTransport.requests, isNotEmpty);
      expect(await db.syncDao.getPendingCloudEntries(), isEmpty);
    });

    test(
        'CloudSyncController reports notConfigured without clientId and offline when disconnected',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final launcher = _FakeBrowserLauncher(
        (_, __) async => Uri.parse('com.projetoleitor.app:/oauth2redirect'),
      );

      final containerUnconfigured = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureTokenStoreProvider.overrideWithValue(InMemorySecureTokenStore()),
          oauthBrowserLauncherProvider.overrideWithValue(launcher),
          cloudOAuthEnvironmentProvider.overrideWithValue(
            const CloudOAuthEnvironment(googleDriveClientId: ''),
          ),
        ],
      );
      addTearDown(containerUnconfigured.dispose);

      final missingRes = await containerUnconfigured
          .read(cloudSyncControllerProvider)
          .connect(CloudProviderType.googleDrive);
      expect(missingRes.outcome, CloudSyncAuthOutcome.notConfigured);
      expect(missingRes.message, contains('GOOGLE_DRIVE_CLIENT_ID'));
      expect(launcher.calls, isEmpty);

      final containerOffline = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureTokenStoreProvider.overrideWithValue(InMemorySecureTokenStore()),
          oauthBrowserLauncherProvider.overrideWithValue(launcher),
          networkProbeProvider.overrideWithValue(() async => false),
          cloudOAuthEnvironmentProvider.overrideWithValue(
            const CloudOAuthEnvironment(googleDriveClientId: 'cli-gdrive'),
          ),
        ],
      );
      addTearDown(containerOffline.dispose);

      final offlineRes = await containerOffline
          .read(cloudSyncControllerProvider)
          .connect(CloudProviderType.googleDrive);
      expect(offlineRes.outcome, CloudSyncAuthOutcome.offline);
      expect(launcher.calls, isEmpty);
    });

    testWidgets(
        'CloudSyncScreen Connects Google Drive, obeys Wi-Fi policy with bypass option, and Disconnects cleanly',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-ui-1',
          title: 'Arquitetura Offline',
          fileHash: 'sha256-ui-1',
          spineColorHex: '#664422',
          pageCount: const Value(24),
          addedAt: 1000,
          updatedAt: 1000,
        ),
      );

      final tokenStore = InMemorySecureTokenStore();
      final settingsStore = InMemoryAppSettingsStore(
        const AppSettings(
          autoSyncEnabled: true,
          autoSyncOnWifiOnly: true,
        ),
      );
      final meteredChecker = _MutableMeteredChecker(unmetered: false);

      final oauthTransport = _FakeOAuthTransport()
        ..handler = (_, __) => OAuthHttpResponse(
              statusCode: 200,
              body: jsonEncode({
                'access_token': 'ui-access-1',
                'refresh_token': 'ui-refresh-1',
                'expires_in': 3600,
              }),
            );

      final cloudTransport = _FakeCloudHttpTransport()
        ..handler = (method, uri, _) {
          if (method == 'GET' && uri.path == '/drive/v3/files') {
            return CloudHttpResponse(
              statusCode: 200,
              bodyBytes: Uint8List.fromList(utf8.encode('{"files":[]}')),
            );
          }
          return CloudHttpResponse(
            statusCode: 200,
            bodyBytes: Uint8List.fromList(
              utf8.encode(jsonEncode({'id': 'drv-ui-1', 'name': 'delta.json'})),
            ),
          );
        };

      final launcher = _FakeBrowserLauncher((authUrl, _) async {
        final st = authUrl.queryParameters['state']!;
        return Uri.parse(
          'com.projetoleitor.app:/oauth2redirect?code=ui-code&state=$st',
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            deviceIdStoreProvider.overrideWithValue(
              InMemoryDeviceIdStore('dev-test-gdrive'),
            ),
            appSettingsStoreProvider.overrideWithValue(settingsStore),
            secureTokenStoreProvider.overrideWithValue(tokenStore),
            oauthBrowserLauncherProvider.overrideWithValue(launcher),
            oauthHttpTransportProvider.overrideWithValue(oauthTransport),
            cloudHttpTransportProvider.overrideWithValue(cloudTransport),
            networkProbeProvider.overrideWithValue(() async => true),
            networkMeteredCheckerProvider.overrideWithValue(meteredChecker),
            cloudOAuthEnvironmentProvider.overrideWithValue(
              const CloudOAuthEnvironment(googleDriveClientId: 'cli-gdrive'),
            ),
          ],
          child: const MaterialApp(
            home: CloudSyncScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      // Tap Conectar on Google Drive while device is on metered cellular data.
      await tester.tap(find.byKey(const ValueKey('btn-connect-gdrive')));
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('btn-sync-bypass-wifi')),
      );

      expect(find.byKey(const ValueKey('btn-disconnect-gdrive')), findsOneWidget);
      expect(find.textContaining('Aguardando Wi-Fi'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('btn-sync-bypass-wifi')),
        findsOneWidget,
      );
      expect(cloudTransport.requests, isEmpty);

      // User overrides Wi-Fi-only policy manually -> delta is uploaded to Drive.
      await tester.tap(find.byKey(const ValueKey('btn-sync-bypass-wifi')));
      await _pumpUntilFound(tester, find.textContaining('Sincronizado'));

      expect(find.textContaining('Sincronizado'), findsOneWidget);
      expect(cloudTransport.requests, isNotEmpty);

      // Tap Desconectar -> clears Keystore token and resets to idle offline.
      await tester.tap(find.byKey(const ValueKey('btn-disconnect-gdrive')));
      await _pumpUntilFound(
        tester,
        find.textContaining('Modo 100% offline'),
      );

      expect(find.byKey(const ValueKey('btn-connect-gdrive')), findsOneWidget);
      expect(await tokenStore.read('gdrive'), isNull);
      expect(find.textContaining('Modo 100% offline'), findsOneWidget);

      await _teardownDriftWidget(tester, db);
    });

    testWidgets(
        'CloudSyncScreen hides unconfigured providers and shows user-friendly message without --dart-define jargon',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            deviceIdStoreProvider.overrideWithValue(
              InMemoryDeviceIdStore('dev-test-unconf'),
            ),
            appSettingsStoreProvider.overrideWithValue(
              InMemoryAppSettingsStore(),
            ),
            secureTokenStoreProvider.overrideWithValue(
              InMemorySecureTokenStore(),
            ),
            cloudOAuthEnvironmentProvider.overrideWithValue(
              const CloudOAuthEnvironment(
                googleDriveClientId: '',
                oneDriveClientId: '',
                dropboxClientId: '',
              ),
            ),
          ],
          child: const MaterialApp(
            home: CloudSyncScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('cloud-not-configured-card')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('btn-connect-gdrive')), findsNothing);
      expect(find.textContaining('--dart-define'), findsNothing);

      await _teardownDriftWidget(tester, db);
    });
  });
}

import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/core/network/oauth2_pkce_client.dart';
import 'package:projeto_leitor/core/network/secure_token_store.dart';
import 'package:projeto_leitor/core/storage/device_id_store.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/llm_client.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/library_home_view.dart';
import 'package:projeto_leitor/features/settings/domain/app_settings.dart';
import 'package:projeto_leitor/features/sync/application/sync_engine.dart';
import 'package:projeto_leitor/features/sync/domain/cloud_storage_provider.dart';

class _SharedCloudStorage implements CloudStorageProvider {
  final Map<String, ({Uint8List bytes, int modifiedAt})> files = {};
  int _clock = 1000;

  @override
  CloudProviderType get type => CloudProviderType.googleDrive;

  @override
  Future<void> deleteFile(String remoteNameOrId) async {
    files.remove(remoteNameOrId);
  }

  @override
  Future<Uint8List?> downloadFile(String remoteNameOrId) async {
    return files[remoteNameOrId]?.bytes;
  }

  @override
  Future<List<CloudFileMetadata>> listAppFiles({String? prefix}) async {
    return files.entries
        .where((e) => prefix == null || e.key.startsWith(prefix))
        .map(
          (e) => CloudFileMetadata(
            id: e.key,
            name: e.key,
            modifiedAtMs: e.value.modifiedAt,
            sizeBytes: e.value.bytes.length,
          ),
        )
        .toList();
  }

  @override
  Future<CloudFileMetadata> uploadFile({
    required String remoteName,
    required Uint8List bytes,
    String contentType = 'application/json',
  }) async {
    files[remoteName] = (bytes: bytes, modifiedAt: ++_clock);
    return CloudFileMetadata(
      id: remoteName,
      name: remoteName,
      modifiedAtMs: _clock,
      sizeBytes: bytes.length,
    );
  }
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
  group('Nível 13 — Produção: deviceId, Voz Segura, Ações & Tela Dividida', () {
    test(
        'FileDeviceIdStore generates unique persistent dev_<uuid> IDs and two SyncEngines converge without collision',
        () async {
      final dirA =
          await Directory.systemTemp.createTemp('projeto_leitor_dev_a_');
      final dirB =
          await Directory.systemTemp.createTemp('projeto_leitor_dev_b_');
      addTearDown(() async {
        if (await dirA.exists()) await dirA.delete(recursive: true);
        if (await dirB.exists()) await dirB.delete(recursive: true);
      });

      final storeA1 = FileDeviceIdStore(directoryProvider: () async => dirA);
      final idA1 = await storeA1.getOrCreateDeviceId();
      final storeA2 = FileDeviceIdStore(directoryProvider: () async => dirA);
      final idA2 = await storeA2.getOrCreateDeviceId();

      final storeB = FileDeviceIdStore(directoryProvider: () async => dirB);
      final idB = await storeB.getOrCreateDeviceId();

      expect(idA1, startsWith('dev_'));
      expect(idA1, isNot('local-device'));
      expect(idA2, equals(idA1));
      expect(idB, startsWith('dev_'));
      expect(idB, isNot(idA1));

      final dbA = AppDatabase.forTesting(NativeDatabase.memory());
      final dbB = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(dbA.close);
      addTearDown(dbB.close);

      final cloud = _SharedCloudStorage();
      final syncA = SyncEngine(
        syncDao: dbA.syncDao,
        deviceIdResolver: storeA2.getOrCreateDeviceId,
        providerResolver: () => cloud,
      );
      final syncB = SyncEngine(
        syncDao: dbB.syncDao,
        deviceIdResolver: storeB.getOrCreateDeviceId,
        providerResolver: () => cloud,
      );
      addTearDown(syncA.dispose);
      addTearDown(syncB.dispose);

      await dbA.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-sync-unique-1',
          title: 'Livro Multi-Dispositivo',
          fileHash: 'hash-multi-1',
          spineColorHex: '#334455',
          addedAt: 1000,
          updatedAt: 1000,
        ),
      );

      final pushA = await syncA.syncNow();
      expect(pushA.status, SyncStatus.synced);
      expect(pushA.lastPushedCount, greaterThan(0));

      final pullB = await syncB.syncNow();
      expect(pullB.status, SyncStatus.synced);
      expect(pullB.lastMergedCount, greaterThan(0));
      expect(await dbB.booksDao.findActiveByHash('hash-multi-1'), isNotNull);
    });

    test(
        'VoiceCloneConfigNotifier persists credentials via SecureSecretStore and deletes cleanly on clear',
        () async {
      final tokenStore = InMemorySecureTokenStore();

      final container1 = ProviderContainer(
        overrides: [
          secureTokenStoreProvider.overrideWithValue(tokenStore),
        ],
      );
      final sub1 = container1.listen(voiceCloneConfigProvider, (_, __) {});
      await Future<void>.delayed(const Duration(milliseconds: 10));

      container1.read(voiceCloneConfigProvider.notifier).set(
            const VoiceCloneConfig(
              apiKey: 'secret-eleven-123',
              voiceId: 'voice-prof-1',
            ),
          );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(await tokenStore.readSecret('voice_clone_config'), isNotNull);
      sub1.close();
      container1.dispose();

      // Re-instantiate in a fresh container -> must hydrate automatically.
      final container2 = ProviderContainer(
        overrides: [
          secureTokenStoreProvider.overrideWithValue(tokenStore),
        ],
      );
      final sub2 = container2.listen(voiceCloneConfigProvider, (_, __) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final hydrated = container2.read(voiceCloneConfigProvider);
      expect(hydrated, isNotNull);
      expect(hydrated!.apiKey, 'secret-eleven-123');
      expect(hydrated.voiceId, 'voice-prof-1');

      container2.read(voiceCloneConfigProvider.notifier).set(null);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(await tokenStore.readSecret('voice_clone_config'), isNull);
      sub2.close();
      container2.dispose();
    });

    test(
        'OAuth2ProviderConfig aligns redirectUri across all providers and llmClientProvider toggles Gemini via key',
        () {
      expect(
        OAuth2ProviderConfig.googleDrive(clientId: 'g').redirectUri,
        'com.projetoleitor.app:/oauth2redirect',
      );
      expect(
        OAuth2ProviderConfig.oneDrive(clientId: 'o').redirectUri,
        'com.projetoleitor.app:/oauth2redirect',
      );
      expect(
        OAuth2ProviderConfig.dropbox(clientId: 'd').redirectUri,
        'com.projetoleitor.app:/oauth2redirect',
      );

      final containerOffline = ProviderContainer(
        overrides: [geminiApiKeyProvider.overrideWithValue('')],
      );
      addTearDown(containerOffline.dispose);
      expect(
        containerOffline.read(llmClientProvider),
        isA<OfflineCuratorLlmClient>(),
      );

      final containerCloud = ProviderContainer(
        overrides: [geminiApiKeyProvider.overrideWithValue('AIza-test-key')],
      );
      addTearDown(containerCloud.dispose);
      expect(
        containerCloud.read(llmClientProvider),
        isA<GeminiLlmClient>(),
      );
    });

    testWidgets(
        'LibraryHomeView exposes Split-Screen entry and BookActionsSheet updates organization, triggers offload/split, and soft-deletes',
        (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-act-1',
          title: 'Clean Architecture',
          author: const Value('Robert C. Martin'),
          fileHash: 'sha-act-1',
          spineColorHex: '#6B4423',
          localPdfPath: const Value('/tmp/clean_arch.pdf'),
          isDownloaded: const Value(true),
          pageCount: const Value(320),
          addedAt: 1000,
          updatedAt: 1000,
        ),
      );

      var splitWorkspaceTapped = false;
      BookWithProgress? splitBookRequested;
      BookWithProgress? offloadRequested;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            appSettingsStoreProvider.overrideWithValue(
              InMemoryAppSettingsStore(
                const AppSettings(enableEntranceAnimation: false),
              ),
            ),
          ],
          child: MaterialApp(
            home: LibraryHomeView(
              onOpenBook: (_) {},
              onOpenSplitWorkspace: () => splitWorkspaceTapped = true,
              onOpenBookInSplit: (item) => splitBookRequested = item,
              onOffloadBook: (item) async {
                offloadRequested = item;
              },
            ),
          ),
        ),
      );
      await _pumpUntilFound(tester, find.text('Expandir'));

      // Top-bar Split Screen entry exists and invokes callback.
      expect(find.byKey(const ValueKey('split-reader-button')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('split-reader-button')));
      expect(splitWorkspaceTapped, isTrue);

      // Expand book shelf block and open BookActionsSheet via more_vert button.
      await tester.ensureVisible(find.text('Expandir').first);
      await tester.tap(find.text('Expandir').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.ensureVisible(
        find.byKey(const ValueKey('book-actions-book-act-1')),
      );
      await tester.tap(find.byKey(const ValueKey('book-actions-book-act-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Toggle Favorito and Lista Para Ler.
      await tester.tap(find.byKey(const ValueKey('action-toggle-favorite')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('action-toggle-to-read')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      // Edit Series, Volume & TTS language.
      await tester.tap(find.byKey(const ValueKey('action-edit-series')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(
        find.byKey(const ValueKey('field-series-name')),
        'Engenharia de Software',
      );
      await tester.enterText(
        find.byKey(const ValueKey('field-series-index')),
        '2',
      );
      await tester.enterText(
        find.byKey(const ValueKey('field-tts-lang')),
        'en-US',
      );
      await tester.tap(find.byKey(const ValueKey('btn-save-book-org')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final updated = await db.booksDao.findActiveByHash('sha-act-1');
      expect(updated, isNotNull);
      expect(updated!.isFavorite, isTrue);
      expect(updated.isToRead, isTrue);
      expect(updated.seriesName, 'Engenharia de Software');
      expect(updated.seriesIndex, 2);
      expect(updated.preferredTtsLanguage, 'en-US');

      // Trigger Open in Split Screen from book menu.
      await tester.ensureVisible(
        find.byKey(const ValueKey('action-open-split')),
      );
      await tester.tap(find.byKey(const ValueKey('action-open-split')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(splitBookRequested?.book.id, 'book-act-1');

      // Reopen sheet and trigger Offload.
      await tester.tap(find.byKey(const ValueKey('book-actions-book-act-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.ensureVisible(
        find.byKey(const ValueKey('action-offload-pdf')),
      );
      await tester.tap(find.byKey(const ValueKey('action-offload-pdf')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(offloadRequested?.book.id, 'book-act-1');

      // Reopen sheet and soft-delete the book.
      await tester.tap(find.byKey(const ValueKey('book-actions-book-act-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.ensureVisible(
        find.byKey(const ValueKey('action-delete-book')),
      );
      await tester.tap(find.byKey(const ValueKey('action-delete-book')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.byKey(const ValueKey('confirm-delete-book')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(await db.booksDao.findActiveByHash('sha-act-1'), isNull);
      final pending = await db.syncDao.getPendingCloudEntries();
      expect(
        pending.any(
          (e) => e.entityId == 'book-act-1' && e.operation == 'delete',
        ),
        isTrue,
      );

      await _teardownDriftWidget(tester, db);
    });
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/core/network/network_probe.dart';
import 'package:projeto_leitor/core/storage/file_vault.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/book_actions_sheet.dart';
import 'package:projeto_leitor/features/settings/domain/app_settings.dart';
import 'package:projeto_leitor/features/sync/application/cloud_pdf_transfer_service.dart';
import 'package:projeto_leitor/features/sync/domain/cloud_storage_provider.dart';

class _InMemoryPdfCloud implements CloudStorageProvider {
  final Map<String, Uint8List> files = {};
  int uploadCount = 0;
  int downloadCount = 0;
  bool corruptNextDownload = false;

  @override
  CloudProviderType get type => CloudProviderType.googleDrive;

  @override
  Future<void> deleteFile(String remoteNameOrId) async {
    files.remove(remoteNameOrId);
  }

  @override
  Future<Uint8List?> downloadFile(String remoteNameOrId) async {
    downloadCount++;
    final data = files[remoteNameOrId];
    if (data == null) return null;
    if (corruptNextDownload) {
      return Uint8List.fromList(utf8.encode('corrupted-pdf-bytes'));
    }
    return data;
  }

  @override
  Future<List<CloudFileMetadata>> listAppFiles({String? prefix}) async {
    return files.entries
        .where((e) => prefix == null || e.key.startsWith(prefix))
        .map(
          (e) => CloudFileMetadata(
            id: 'drv_${e.key}',
            name: e.key,
            sizeBytes: e.value.length,
          ),
        )
        .toList();
  }

  @override
  Future<CloudFileMetadata> uploadFile({
    required String remoteName,
    required Uint8List bytes,
    String contentType = 'application/pdf',
  }) async {
    uploadCount++;
    files[remoteName] = Uint8List.fromList(bytes);
    return CloudFileMetadata(
      id: 'drv_$remoteName',
      name: remoteName,
      sizeBytes: bytes.length,
    );
  }
}

class _FixedMeteredChecker implements NetworkMeteredChecker {
  _FixedMeteredChecker(this.unmetered);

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

Future<void> _pumpUntil(
  WidgetTester tester,
  Future<bool> Function() predicate, {
  int maxAttempts = 40,
}) async {
  for (var i = 0; i < maxAttempts; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    final ok = await tester.runAsync(predicate);
    if (ok == true) return;
  }
}

void main() {
  group('Nível 14 — Cloud PDF Binary Sync + SHA-256 + Wi-Fi Policy', () {
    test(
        'uploads PDF once with deduplication and downloads cleanly onto second device with SHA-256 verification',
        () async {
      final dirA =
          await Directory.systemTemp.createTemp('lvl14_vault_a_');
      final dirB =
          await Directory.systemTemp.createTemp('lvl14_vault_b_');
      addTearDown(() async {
        if (await dirA.exists()) await dirA.delete(recursive: true);
        if (await dirB.exists()) await dirB.delete(recursive: true);
      });

      final vaultA = FileVault(rootDirectoryProvider: () async => dirA);
      final vaultB = FileVault(rootDirectoryProvider: () async => dirB);
      final dbA = AppDatabase.forTesting(NativeDatabase.memory());
      final dbB = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(dbA.close);
      addTearDown(dbB.close);

      final pdfBytes = Uint8List.fromList(
        utf8.encode('%PDF-1.7\n1 0 obj\n<<>>\nendobj\ntrailer\n%%EOF\n'),
      );
      final pdfHash = sha256.convert(pdfBytes).toString();
      final sourceFile = File(p.join(dirA.path, 'sample.pdf'));
      await sourceFile.writeAsBytes(pdfBytes, flush: true);
      final storedPathA = await vaultA.storePdf(
        sourceFile: sourceFile,
        fileHash: pdfHash,
      );

      await dbA.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-cloud-1',
          title: 'Livro Binário Nuvem',
          fileHash: pdfHash,
          localPdfPath: Value(storedPathA),
          isDownloaded: const Value(true),
          spineColorHex: '#5B3A29',
          addedAt: 1000,
          updatedAt: 1000,
        ),
      );

      // Device B starts with only synced metadata (`isDownloaded = false`).
      await dbB.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-cloud-1',
          title: 'Livro Binário Nuvem',
          fileHash: pdfHash,
          localPdfPath: const Value(null),
          isDownloaded: const Value(false),
          spineColorHex: '#5B3A29',
          addedAt: 1000,
          updatedAt: 1000,
        ),
      );

      final cloud = _InMemoryPdfCloud();
      final serviceA = CloudPdfTransferService(
        booksDao: dbA.booksDao,
        fileVault: vaultA,
        providerResolver: () => cloud,
      );
      final serviceB = CloudPdfTransferService(
        booksDao: dbB.booksDao,
        fileVault: vaultB,
        providerResolver: () => cloud,
      );
      addTearDown(serviceA.dispose);
      addTearDown(serviceB.dispose);

      // 1st upload pushes binary to `pdfs/<hash>.pdf`.
      final firstUp = await serviceA.uploadBookPdf('book-cloud-1');
      expect(firstUp.outcome, CloudPdfTransferOutcome.uploaded);
      expect(cloud.uploadCount, 1);
      expect(cloud.files.keys.single, 'pdfs/$pdfHash.pdf');

      // 2nd upload deduplicates against cloud without re-uploading.
      final secondUp = await serviceA.uploadBookPdf('book-cloud-1');
      expect(secondUp.outcome, CloudPdfTransferOutcome.alreadyInCloud);
      expect(cloud.uploadCount, 1);

      // Device B downloads on demand into its FileVault and verifies SHA-256.
      final downB = await serviceB.downloadBookPdf('book-cloud-1');
      expect(downB.outcome, CloudPdfTransferOutcome.downloaded);
      expect(downB.localPdfPath, isNotNull);
      expect(await File(downB.localPdfPath!).readAsBytes(), pdfBytes);

      final reloadedB = await dbB.booksDao.findById('book-cloud-1');
      expect(reloadedB!.isDownloaded, isTrue);
      expect(reloadedB.localPdfPath, downB.localPdfPath);
    });

    test(
        'rejects tampered cloud PDF bytes failing SHA-256 check and keeps book offloaded',
        () async {
      final dir = await Directory.systemTemp.createTemp('lvl14_corrupt_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final vault = FileVault(rootDirectoryProvider: () async => dir);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final validBytes = Uint8List.fromList(utf8.encode('%PDF-1.7 valid'));
      final validHash = sha256.convert(validBytes).toString();
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-corrupt-1',
          title: 'Livro Corrompido',
          fileHash: validHash,
          localPdfPath: const Value(null),
          isDownloaded: const Value(false),
          spineColorHex: '#332211',
          addedAt: 1000,
          updatedAt: 1000,
        ),
      );

      final cloud = _InMemoryPdfCloud()
        ..files['pdfs/$validHash.pdf'] = validBytes
        ..corruptNextDownload = true;

      final service = CloudPdfTransferService(
        booksDao: db.booksDao,
        fileVault: vault,
        providerResolver: () => cloud,
      );
      addTearDown(service.dispose);

      final res = await service.downloadBookPdf('book-corrupt-1');
      expect(res.outcome, CloudPdfTransferOutcome.corrupt);
      expect(await vault.totalBooksDiskBytes(), 0);

      final bookAfter = await db.booksDao.findById('book-corrupt-1');
      expect(bookAfter!.isDownloaded, isFalse);
      expect(bookAfter.localPdfPath, isNull);
    });

    test(
        'respects autoSyncOnWifiOnly before uploading/downloading and supports bypassWifiOnly',
        () async {
      final dir = await Directory.systemTemp.createTemp('lvl14_wifi_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final vault = FileVault(rootDirectoryProvider: () async => dir);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.7 wifi test'));
      final pdfHash = sha256.convert(pdfBytes).toString();
      final src = File(p.join(dir.path, 'wifi.pdf'));
      await src.writeAsBytes(pdfBytes, flush: true);
      final localPath = await vault.storePdf(sourceFile: src, fileHash: pdfHash);

      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-wifi-up',
          title: 'Livro Wi-Fi Upload',
          fileHash: pdfHash,
          localPdfPath: Value(localPath),
          isDownloaded: const Value(true),
          spineColorHex: '#445566',
          addedAt: 1000,
          updatedAt: 1000,
        ),
      );

      final cloud = _InMemoryPdfCloud();
      const unmetered = false;
      final service = CloudPdfTransferService(
        booksDao: db.booksDao,
        fileVault: vault,
        providerResolver: () => cloud,
        isOnline: () async => true,
        isUnmeteredConnection: () async => unmetered,
        isWifiOnlyEnabled: () => true,
      );
      addTearDown(service.dispose);

      // Metered connection -> blocked cleanly before HTTP upload.
      final blocked = await service.uploadPendingLocalBooks();
      expect(blocked.waitingForWifiCount, 1);
      expect(cloud.uploadCount, 0);

      // Explicit mobile-data override succeeds.
      final forced = await service.uploadPendingLocalBooks(bypassWifiOnly: true);
      expect(forced.uploadedCount, 1);
      expect(cloud.uploadCount, 1);
    });

    testWidgets(
        'BookActionsSheet downloads offloaded PDF from cloud and uploads local PDF on demand',
        (tester) async {
      final dir = Directory.systemTemp.createTempSync('lvl14_widget_');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });

      final vault = FileVault(rootDirectoryProvider: () async => dir);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final cloud = _InMemoryPdfCloud();

      final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.7 widget sync'));
      final pdfHash = sha256.convert(pdfBytes).toString();
      cloud.files['pdfs/$pdfHash.pdf'] = pdfBytes;

      final localBytes = Uint8List.fromList(utf8.encode('%PDF-1.7 local up'));
      final localHash = sha256.convert(localBytes).toString();

      late final BookWithProgress offloadedItem;
      late final BookWithProgress localItem;

      await tester.runAsync(() async {
        // Book 1: offloaded -> should show action-download-pdf-cloud.
        await db.booksDao.insertImportedBook(
          book: BooksCompanion.insert(
            id: 'book-offloaded',
            title: 'Livro Remoto',
            fileHash: pdfHash,
            localPdfPath: const Value(null),
            isDownloaded: const Value(false),
            spineColorHex: '#553322',
            addedAt: 1000,
            updatedAt: 1000,
          ),
        );
        offloadedItem = BookWithProgress(
          book: (await db.booksDao.findById('book-offloaded'))!,
          progress: null,
        );

        // Book 2: local downloaded -> should show action-upload-pdf-cloud.
        final src2 = File(p.join(dir.path, 'local2.pdf'));
        src2.writeAsBytesSync(localBytes, flush: true);
        final localPath2 = await vault.storePdf(
          sourceFile: src2,
          fileHash: localHash,
        );
        await db.booksDao.insertImportedBook(
          book: BooksCompanion.insert(
            id: 'book-local-up',
            title: 'Livro Local',
            fileHash: localHash,
            localPdfPath: Value(localPath2),
            isDownloaded: const Value(true),
            spineColorHex: '#224466',
            addedAt: 2000,
            updatedAt: 2000,
          ),
        );
        localItem = BookWithProgress(
          book: (await db.booksDao.findById('book-local-up'))!,
          progress: null,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            fileVaultProvider.overrideWithValue(vault),
            appSettingsStoreProvider.overrideWithValue(
              InMemoryAppSettingsStore(
                const AppSettings(
                  enableEntranceAnimation: false,
                  autoSyncOnWifiOnly: false,
                ),
              ),
            ),
            networkProbeProvider.overrideWithValue(() async => true),
            networkMeteredCheckerProvider.overrideWithValue(
              _FixedMeteredChecker(true),
            ),
            cloudStorageProvider.overrideWithValue(cloud),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  return Column(
                    children: [
                      ElevatedButton(
                        key: const ValueKey('open-offloaded'),
                        onPressed: () {
                          ref
                              .read(activeCloudProviderTypeProvider.notifier)
                              .select(CloudProviderType.googleDrive);
                          showModalBottomSheet<void>(
                            context: context,
                            builder: (_) =>
                                BookActionsSheet(item: offloadedItem),
                          );
                        },
                        child: const Text('Offloaded'),
                      ),
                      ElevatedButton(
                        key: const ValueKey('open-local'),
                        onPressed: () {
                          ref
                              .read(activeCloudProviderTypeProvider.notifier)
                              .select(CloudProviderType.googleDrive);
                          showModalBottomSheet<void>(
                            context: context,
                            builder: (_) => BookActionsSheet(item: localItem),
                          );
                        },
                        child: const Text('Local'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      // Test download via BookActionsSheet.
      await tester.tap(find.byKey(const ValueKey('open-offloaded')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.ensureVisible(
        find.byKey(const ValueKey('action-download-pdf-cloud')),
      );
      await tester.tap(find.byKey(const ValueKey('action-download-pdf-cloud')));
      await _pumpUntil(tester, () async {
        final row = await db.booksDao.findById('book-offloaded');
        return row?.isDownloaded == true;
      });
      await tester.pump(const Duration(milliseconds: 350));

      final downloadedRow = await tester.runAsync(
        () => db.booksDao.findById('book-offloaded'),
      );
      expect(downloadedRow!.isDownloaded, isTrue);
      expect(downloadedRow.localPdfPath, isNotNull);

      // Test upload via BookActionsSheet.
      await tester.tap(find.byKey(const ValueKey('open-local')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.ensureVisible(
        find.byKey(const ValueKey('action-upload-pdf-cloud')),
      );
      await tester.tap(find.byKey(const ValueKey('action-upload-pdf-cloud')));
      await _pumpUntil(tester, () async {
        final row = await db.booksDao.findById('book-local-up');
        return row?.cloudFileId != null;
      });
      await tester.pump(const Duration(milliseconds: 350));

      final uploadedRow = await tester.runAsync(
        () => db.booksDao.findById('book-local-up'),
      );
      expect(uploadedRow!.cloudFileId, 'drv_pdfs/$localHash.pdf');
      expect(cloud.files.containsKey('pdfs/$localHash.pdf'), isTrue);

      await _teardownDriftWidget(tester, db);
    });
  });
}

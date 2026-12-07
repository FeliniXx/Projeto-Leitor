import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';
import 'package:projeto_leitor/core/storage/file_vault.dart';
import 'package:projeto_leitor/features/sync/application/sync_engine.dart';
import 'package:projeto_leitor/features/sync/domain/cloud_storage_provider.dart';

class _InMemoryCloudStorage implements CloudStorageProvider {
  final Map<String, ({Uint8List bytes, int modifiedAt})> files = {};
  int _clock = 1000;
  bool failWith503 = false;
  bool dropMidUpload = false;

  @override
  CloudProviderType get type => CloudProviderType.googleDrive;

  @override
  Future<List<CloudFileMetadata>> listAppFiles({String? prefix}) async {
    if (failWith503) {
      throw const CloudStorageException(
        'Serviço indisponível',
        statusCode: 503,
        isRetryable: true,
      );
    }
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
  Future<Uint8List?> downloadFile(String remoteNameOrId) async {
    if (failWith503) {
      throw const CloudStorageException(
        'Serviço indisponível',
        statusCode: 503,
        isRetryable: true,
      );
    }
    return files[remoteNameOrId]?.bytes;
  }

  @override
  Future<CloudFileMetadata> uploadFile({
    required String remoteName,
    required Uint8List bytes,
    String contentType = 'application/json',
  }) async {
    if (failWith503) {
      throw const CloudStorageException(
        'Serviço indisponível',
        statusCode: 503,
        isRetryable: true,
      );
    }
    if (dropMidUpload) {
      // Simulate truncated remote write followed by sudden connection drop.
      _clock += 10;
      final truncated =
          bytes.sublist(0, bytes.length > 12 ? 12 : bytes.length);
      files[remoteName] =
          (bytes: Uint8List.fromList(truncated), modifiedAt: _clock);
      throw const CloudStorageException(
        'Conexão interrompida durante o upload do delta bundle.',
        isRetryable: true,
      );
    }
    _clock += 10;
    files[remoteName] = (bytes: Uint8List.fromList(bytes), modifiedAt: _clock);
    return CloudFileMetadata(
      id: remoteName,
      name: remoteName,
      modifiedAtMs: _clock,
      sizeBytes: bytes.length,
    );
  }

  @override
  Future<void> deleteFile(String remoteNameOrId) async {
    files.remove(remoteNameOrId);
  }
}

void main() {
  late AppDatabase deviceA;
  late AppDatabase deviceB;
  late _InMemoryCloudStorage cloud;
  late SyncEngine syncA;
  late SyncEngine syncB;
  late int clockMs;

  setUp(() async {
    deviceA = AppDatabase.forTesting(NativeDatabase.memory());
    deviceB = AppDatabase.forTesting(NativeDatabase.memory());
    cloud = _InMemoryCloudStorage();
    clockMs = 1700000000000;

    syncA = SyncEngine(
      syncDao: deviceA.syncDao,
      deviceId: 'tablet-A',
      providerResolver: () => cloud,
      now: () => DateTime.fromMillisecondsSinceEpoch(clockMs += 100),
    );
    syncB = SyncEngine(
      syncDao: deviceB.syncDao,
      deviceId: 'phone-B',
      providerResolver: () => cloud,
      now: () => DateTime.fromMillisecondsSinceEpoch(clockMs += 100),
    );

    // Seed identical initial book on Device A and sync to Device B.
    await deviceA.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'book-shared',
        title: 'Arquitetura Offline-First',
        author: const Value('Autor'),
        fileHash: 'sha256-shared',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(200),
        addedAt: 1000,
        updatedAt: 1000,
      ),
    );
    await syncA.syncNow();
    await syncB.syncNow();
  });

  tearDown(() async {
    await syncA.dispose();
    await syncB.dispose();
    await deviceA.close();
    await deviceB.close();
  });

  test('simultaneous offline annotations, sticky notes and progress on 2 devices converge losslessly',
      () async {
    // Device A offline: highlight on page 10 + sticky note on page 10 + reads to page 45
    await deviceA.annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: 'ann-A-p10',
        bookId: 'book-shared',
        pageNumber: 10,
        kind: AnnotationKind.magneticHighlight.storageValue,
        colorHex: '#FFE066',
        strokeWidth: 12.0,
        geometryJson: '{"v":1,"rects":[]}',
        boundsMinX: 0.1,
        boundsMinY: 0.2,
        boundsMaxX: 0.6,
        boundsMaxY: 0.25,
        extractedText: const Value('Trecho página 10'),
        createdAt: 2000,
        updatedAt: 2000,
      ),
    );
    await deviceA.annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: 'note-A-p10',
        bookId: 'book-shared',
        pageNumber: 10,
        relX: 0.2,
        relY: 0.3,
        colorHex: '#FFF3A8',
        content: 'Nota do Tablet A',
        createdAt: 2000,
        updatedAt: 2000,
      ),
    );
    await deviceA.booksDao.updateReadingProgress(
      bookId: 'book-shared',
      currentPage: 45,
      additionalSeconds: 300,
    );

    // Wait 5ms so Device B has a strictly newer lastReadAt timestamp
    await Future<void>.delayed(const Duration(milliseconds: 5));

    // Device B offline: freehand ink on page 25 + sticky note on page 25 + reads page 30
    await deviceB.annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: 'ann-B-p25',
        bookId: 'book-shared',
        pageNumber: 25,
        kind: AnnotationKind.freehandInk.storageValue,
        colorHex: '#1E293B',
        strokeWidth: 2.5,
        geometryJson: '{"v":1,"pts":[]}',
        boundsMinX: 0.7,
        boundsMinY: 0.6,
        boundsMaxX: 0.9,
        boundsMaxY: 0.8,
        createdAt: 2100,
        updatedAt: 2100,
      ),
    );
    await deviceB.annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: 'note-B-p25',
        bookId: 'book-shared',
        pageNumber: 25,
        relX: 0.75,
        relY: 0.5,
        colorHex: '#FFF3A8',
        content: 'Nota do Celular B',
        createdAt: 2100,
        updatedAt: 2100,
      ),
    );
    await deviceB.booksDao.updateReadingProgress(
      bookId: 'book-shared',
      currentPage: 30,
      additionalSeconds: 120,
    );

    // Synchronize both devices
    expect((await syncA.syncNow()).status, SyncStatus.synced);
    expect((await syncB.syncNow()).status, SyncStatus.synced);
    expect((await syncA.syncNow()).status, SyncStatus.synced);

    // Both devices must have BOTH annotations (zero loss!)
    final aP10 =
        await deviceA.annotationsDao.watchPageAnnotations('book-shared', 10).first;
    final aP25 =
        await deviceA.annotationsDao.watchPageAnnotations('book-shared', 25).first;
    final bP10 =
        await deviceB.annotationsDao.watchPageAnnotations('book-shared', 10).first;
    final bP25 =
        await deviceB.annotationsDao.watchPageAnnotations('book-shared', 25).first;

    expect(aP10.map((a) => a.id), equals(['ann-A-p10']));
    expect(aP25.map((a) => a.id), equals(['ann-B-p25']));
    expect(bP10.map((a) => a.id), equals(['ann-A-p10']));
    expect(bP25.map((a) => a.id), equals(['ann-B-p25']));

    // Both devices must have BOTH sticky notes
    final aNotes25 =
        await deviceA.annotationsDao.watchPageStickyNotes('book-shared', 25).first;
    final bNotes10 =
        await deviceB.annotationsDao.watchPageStickyNotes('book-shared', 10).first;
    expect(aNotes25.single.content, equals('Nota do Celular B'));
    expect(bNotes10.single.content, equals('Nota do Tablet A'));

    // Progress convergence: max(furthestPage) == 45, currentPage == 30 (newest lastReadAt)
    final progA = (await deviceA.select(deviceA.readingProgresses).get()).single;
    final progB = (await deviceB.select(deviceB.readingProgresses).get()).single;
    expect(progA.furthestPage, equals(45));
    expect(progB.furthestPage, equals(45));
    expect(progA.currentPage, equals(30));
    expect(progB.currentPage, equals(30));
    expect(progA.totalReadingSeconds, equals(300));
    expect(progB.totalReadingSeconds, equals(300));
  });

  test('tombstone deletion wins over older concurrent edit across devices',
      () async {
    await deviceA.annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: 'note-conflict',
        bookId: 'book-shared',
        pageNumber: 5,
        relX: 0.4,
        relY: 0.4,
        colorHex: '#FFF3A8',
        content: 'Versão original',
        createdAt: 3000,
        updatedAt: 3000,
      ),
    );
    await syncA.syncNow();
    await syncB.syncNow();

    // Device A edits first, then Device B soft-deletes later
    await deviceA.annotationsDao
        .updateStickyNoteContent('note-conflict', 'Editado antes');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await deviceB.annotationsDao.softDeleteStickyNote('note-conflict');

    await syncA.syncNow();
    await syncB.syncNow();
    await syncA.syncNow();

    expect(
      await deviceA.annotationsDao.watchPageStickyNotes('book-shared', 5).first,
      isEmpty,
    );
    expect(
      await deviceB.annotationsDao.watchPageStickyNotes('book-shared', 5).first,
      isEmpty,
    );
  });

  test('applies exponential backoff on transient 503 without dropping sync_queue entries',
      () async {
    await deviceA.annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: 'note-retry',
        bookId: 'book-shared',
        pageNumber: 2,
        relX: 0.1,
        relY: 0.1,
        colorHex: '#FFF3A8',
        content: 'Pendente offline',
        createdAt: 4000,
        updatedAt: 4000,
      ),
    );

    cloud.failWith503 = true;
    final fail1 = await syncA.syncNow();
    expect(fail1.status, SyncStatus.error);
    expect(fail1.consecutiveFailures, equals(1));
    expect(fail1.nextRetryDelay, equals(const Duration(seconds: 2)));

    final fail2 = await syncA.syncNow();
    expect(fail2.consecutiveFailures, equals(2));
    expect(fail2.nextRetryDelay, equals(const Duration(seconds: 4)));

    final pending = await deviceA.syncDao.getPendingCloudEntries();
    expect(pending, isNotEmpty);
    expect(pending.first.retryCount, equals(2));

    // Recover connectivity -> drains queue cleanly
    cloud.failWith503 = false;
    final ok = await syncA.syncNow();
    expect(ok.status, SyncStatus.synced);
    expect(ok.consecutiveFailures, equals(0));
    expect(await deviceA.syncDao.getPendingCloudEntries(), isEmpty);
  });

  test('recovers cleanly from mid-upload network drop without losing data or poisoning peer device',
      () async {
    await deviceA.annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: 'ann-mid-drop',
        bookId: 'book-shared',
        pageNumber: 12,
        kind: AnnotationKind.freehandInk.storageValue,
        colorHex: '#9B2C2C',
        strokeWidth: 2.8,
        geometryJson: '{"v":1,"pts":[{"x":0.1,"y":0.1,"p":0.5,"t":1}]}',
        boundsMinX: 0.1,
        boundsMinY: 0.1,
        boundsMaxX: 0.2,
        boundsMaxY: 0.2,
        createdAt: 5000,
        updatedAt: 5000,
      ),
    );

    // 1. Network drops mid-upload leaving a truncated JSON file in the cloud.
    cloud.dropMidUpload = true;
    final interrupted = await syncA.syncNow();
    expect(interrupted.status, SyncStatus.error);
    expect(interrupted.nextRetryDelay, equals(const Duration(seconds: 2)));
    // Queue entry MUST remain intact for retry.
    expect(await deviceA.syncDao.getPendingCloudEntries(), isNotEmpty);

    // 2. Device B syncs while the truncated file sits in the cloud -> ignores corrupt file safely.
    final peerDuringCorrupt = await syncB.syncNow();
    expect(peerDuringCorrupt.status, SyncStatus.synced);

    // 3. Network recovers: Device A retries upload, Device B pulls valid delta cleanly.
    cloud.dropMidUpload = false;
    expect((await syncA.syncNow()).status, SyncStatus.synced);
    expect(await deviceA.syncDao.getPendingCloudEntries(), isEmpty);

    expect((await syncB.syncNow()).status, SyncStatus.synced);
    final peerAnns = await deviceB.annotationsDao
        .watchPageAnnotations('book-shared', 12)
        .first;
    expect(peerAnns.map((a) => a.id), equals(['ann-mid-drop']));
  });

  test('CloudPathSanitizer and FileVault reject path traversal & control chars',
      () {
    expect(
      () => CloudPathSanitizer.sanitizeRelativePath('../secrets.json'),
      throwsArgumentError,
    );
    expect(
      () => CloudPathSanitizer.sanitizeRelativePath('deltas/../../evil.json'),
      throwsArgumentError,
    );
    expect(
      () => CloudPathSanitizer.sanitizeRelativePath('deltas\\bad.json'),
      throwsArgumentError,
    );
    expect(
      CloudPathSanitizer.sanitizeRelativePath('/deltas/ok_1.sync.json'),
      equals('deltas/ok_1.sync.json'),
    );
    expect(
      CloudPathSanitizer.sanitizeDeviceId('tab/../../A!'),
      equals('tab_______A_'),
    );
    expect(
      () => FileVault.assertSafeFileKey('../escape'),
      throwsArgumentError,
    );
    expect(
      FileVault.assertSafeFileKey('abcdef123456'),
      equals('abcdef123456'),
    );
  });

  test('converges v2 bookmarks, series/favorites/language metadata and TTS sync without overwriting local download state',
      () async {
    // Device A marks book favorite, assigns series, sets TTS language, adds bookmark & TTS position.
    await deviceA.booksDao.updateBookOrganization(
      bookId: 'book-shared',
      seriesName: 'Série Fundamentos',
      seriesIndex: 2,
      isFavorite: true,
      isToRead: true,
      preferredTtsLanguage: 'pt-BR',
    );
    await deviceA.bookmarksDao.upsertBookmark(
      BookmarksCompanion.insert(
        id: 'bm-A-1',
        bookId: 'book-shared',
        pageNumber: 18,
        label: 'Referência Principal',
        note: const Value('Usar no capítulo 3'),
        createdAt: 6000,
        updatedAt: 6000,
      ),
    );
    await deviceA.booksDao.updateTtsSyncPosition(
      bookId: 'book-shared',
      lastTtsPage: 18,
      lastTtsSegmentIndex: 3,
    );

    // Device B (offline) adds its own bookmark on page 77 and marks its local copy as downloaded.
    await deviceB.booksDao.markBookDownloaded(
      bookId: 'book-shared',
      localPdfPath: '/vault/phoneB/book-shared.pdf',
    );
    await deviceB.bookmarksDao.upsertBookmark(
      BookmarksCompanion.insert(
        id: 'bm-B-1',
        bookId: 'book-shared',
        pageNumber: 77,
        label: 'Apêndice',
        createdAt: 6010,
        updatedAt: 6010,
      ),
    );

    // Both sync cleanly.
    expect((await syncA.syncNow()).status, SyncStatus.synced);
    expect((await syncB.syncNow()).status, SyncStatus.synced);
    expect((await syncA.syncNow()).status, SyncStatus.synced);

    final bookB = (await deviceB.booksDao.findById('book-shared'))!;
    expect(bookB.seriesName, equals('Série Fundamentos'));
    expect(bookB.seriesIndex, equals(2));
    expect(bookB.isFavorite, isTrue);
    expect(bookB.isToRead, isTrue);
    expect(bookB.preferredTtsLanguage, equals('pt-BR'));
    // Device B's local download state was NOT clobbered by Device A.
    expect(bookB.isDownloaded, isTrue);
    expect(bookB.localPdfPath, equals('/vault/phoneB/book-shared.pdf'));

    final progressB = await (deviceB.select(deviceB.readingProgresses)
          ..where((t) => t.bookId.equals('book-shared')))
        .getSingle();
    expect(progressB.lastTtsPage, equals(18));
    expect(progressB.lastTtsSegmentIndex, equals(3));

    final bookmarksA = await deviceA.bookmarksDao.getBookBookmarks('book-shared');
    final bookmarksB = await deviceB.bookmarksDao.getBookBookmarks('book-shared');
    expect(
      bookmarksA.map((b) => b.id).toSet(),
      equals({'bm-A-1', 'bm-B-1'}),
    );
    expect(
      bookmarksB.map((b) => b.id).toSet(),
      equals({'bm-A-1', 'bm-B-1'}),
    );

    // Tombstone soft delete propagates cleanly.
    await deviceB.bookmarksDao.softDeleteBookmark('bm-A-1');
    expect((await syncB.syncNow()).status, SyncStatus.synced);
    expect((await syncA.syncNow()).status, SyncStatus.synced);

    final afterDeleteA =
        await deviceA.bookmarksDao.getBookBookmarks('book-shared');
    expect(afterDeleteA.map((b) => b.id), equals(['bm-B-1']));
  });
}

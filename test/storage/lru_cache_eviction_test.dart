import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';
import 'package:projeto_leitor/core/storage/cache_eviction_service.dart';
import 'package:projeto_leitor/core/storage/file_vault.dart';
import 'package:projeto_leitor/features/library_import/application/import_book_service.dart';
import 'package:projeto_leitor/features/library_import/domain/pdf_metadata_extractor.dart';

class _StubMetadataExtractor implements PdfMetadataExtractor {
  @override
  Future<ExtractedPdfMetadata> extract({
    required String pdfPath,
    required String fallbackFileName,
    required String fileHash,
  }) async {
    return ExtractedPdfMetadata(
      title: fallbackFileName.replaceAll('.pdf', ''),
      author: 'Autor Teste',
      pageCount: 180,
      spineColorHex: '#324A6D',
      coverPngBytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
    );
  }
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late FileVault vault;
  late ImportBookService importService;
  late DateTime currentTime;
  late CacheEvictionService evictionService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('lru_cache_test_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    vault = FileVault(rootDirectoryProvider: () async => tempDir);
    importService = ImportBookService(
      booksDao: db.booksDao,
      fileVault: vault,
      metadataExtractor: _StubMetadataExtractor(),
    );
    currentTime = DateTime(2026, 7, 1, 12);
    evictionService = CacheEvictionService(
      fileVault: vault,
      booksDao: db.booksDao,
      ttsCacheDao: db.ttsCacheDao,
      clock: () => currentTime,
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('offloads local PDF keeping metadata and reconnects 100% via SHA-256 on reimport',
      () async {
    final sourcePdf = File(p.join(tempDir.path, 'arquitetura_offline.pdf'));
    await sourcePdf.writeAsBytes(List<int>.filled(4096, 42));

    final imported = await importService.importLocalPdf(sourcePdf);
    expect(imported.wasDuplicate, isFalse);
    expect(imported.wasReconnected, isFalse);

    final bookBefore = (await db.booksDao.findById(imported.bookId))!;
    final originalPdfPath = bookBefore.localPdfPath!;
    final originalCoverPath = bookBefore.coverImagePath!;
    expect(await File(originalPdfPath).exists(), isTrue);
    expect(await File(originalCoverPath).exists(), isTrue);

    // Add reading progress, bookmark, S Pen annotation, and sticky note.
    await db.booksDao.updateReadingProgress(
      bookId: imported.bookId,
      currentPage: 55,
      additionalSeconds: 420,
    );
    await db.bookmarksDao.upsertBookmark(
      BookmarksCompanion.insert(
        id: 'bm-keep',
        bookId: imported.bookId,
        pageNumber: 55,
        label: 'Ponto chave',
        createdAt: 1000,
        updatedAt: 1000,
      ),
    );
    await db.annotationsDao.insertAnnotation(
      AnnotationsCompanion.insert(
        id: 'ann-keep',
        bookId: imported.bookId,
        pageNumber: 55,
        kind: AnnotationKind.magneticHighlight.storageValue,
        colorHex: '#FFE066',
        strokeWidth: 12.0,
        geometryJson: '{"v":1,"rects":[]}',
        boundsMinX: 0.1,
        boundsMinY: 0.2,
        boundsMaxX: 0.8,
        boundsMaxY: 0.25,
        extractedText: const Value('Trecho preservado'),
        createdAt: 1001,
        updatedAt: 1001,
      ),
    );
    await db.annotationsDao.insertStickyNote(
      StickyNotesCompanion.insert(
        id: 'note-keep',
        bookId: imported.bookId,
        pageNumber: 55,
        relX: 0.4,
        relY: 0.5,
        colorHex: '#FFF3A8',
        content: 'Post-it preservado',
        createdAt: 1002,
        updatedAt: 1002,
      ),
    );

    // Offload local PDF binary.
    final freedBytes = await importService.offloadLocalPdf(imported.bookId);
    expect(freedBytes, equals(4096));
    expect(await File(originalPdfPath).exists(), isFalse);
    expect(await File(originalCoverPath).exists(), isTrue);

    final offloadedBook = (await db.booksDao.findById(imported.bookId))!;
    expect(offloadedBook.isDownloaded, isFalse);
    expect(offloadedBook.localPdfPath, isNull);

    // Re-import the exact same PDF bytes under a different file name.
    final reDownloaded = File(p.join(tempDir.path, 'rebaixado_copia.pdf'));
    await reDownloaded.writeAsBytes(List<int>.filled(4096, 42));
    final reconnected = await importService.importLocalPdf(reDownloaded);

    expect(reconnected.bookId, equals(imported.bookId));
    expect(reconnected.wasDuplicate, isFalse);
    expect(reconnected.wasReconnected, isTrue);

    final restoredBook = (await db.booksDao.findById(imported.bookId))!;
    expect(restoredBook.isDownloaded, isTrue);
    expect(restoredBook.localPdfPath, isNotNull);
    expect(await File(restoredBook.localPdfPath!).exists(), isTrue);

    final progress = await (db.select(db.readingProgresses)
          ..where((t) => t.bookId.equals(imported.bookId)))
        .getSingle();
    expect(progress.currentPage, equals(55));
    expect(
      (await db.bookmarksDao.getBookBookmarks(imported.bookId))
          .map((b) => b.label),
      equals(['Ponto chave']),
    );
    expect(
      await db.annotationsDao.watchPageAnnotations(imported.bookId, 55).first,
      hasLength(1),
    );
    expect(
      await db.annotationsDao.watchPageStickyNotes(imported.bookId, 55).first,
      hasLength(1),
    );
  });

  test('enforces LRU quota and maxAge on tts_audio_caches & FileVault without touching active book',
      () async {
    // Seed 3 books of 500 bytes each -> 1500 bytes total.
    final pdf1 = File(p.join(tempDir.path, 'b1.pdf'))
      ..writeAsBytesSync(List<int>.filled(500, 1));
    final pdf2 = File(p.join(tempDir.path, 'b2.pdf'))
      ..writeAsBytesSync(List<int>.filled(500, 2));
    final pdf3 = File(p.join(tempDir.path, 'b3.pdf'))
      ..writeAsBytesSync(List<int>.filled(500, 3));

    final r1 = await importService.importLocalPdf(pdf1);
    final r2 = await importService.importLocalPdf(pdf2);
    final r3 = await importService.importLocalPdf(pdf3);

    // Control lastReadAt timestamps so r1 is oldest, r2 is middle (protected), r3 is newest.
    await (db.update(db.readingProgresses)
          ..where((t) => t.bookId.equals(r1.bookId)))
        .write(const ReadingProgressesCompanion(lastReadAt: Value(100)));
    await (db.update(db.readingProgresses)
          ..where((t) => t.bookId.equals(r2.bookId)))
        .write(const ReadingProgressesCompanion(lastReadAt: Value(200)));
    await (db.update(db.readingProgresses)
          ..where((t) => t.bookId.equals(r3.bookId)))
        .write(const ReadingProgressesCompanion(lastReadAt: Value(300)));

    // Seed 3 TTS audio files (.opus and .mp3) of 400 bytes each -> 1200 bytes total.
    final ttsDir = await vault.getTtsCacheDirectory();
    final aOld = File(p.join(ttsDir.path, 'old.opus'))
      ..writeAsBytesSync(List<int>.filled(400, 7));
    final aMid = File(p.join(ttsDir.path, 'mid.mp3'))
      ..writeAsBytesSync(List<int>.filled(400, 8));
    final aNew = File(p.join(ttsDir.path, 'new.opus'))
      ..writeAsBytesSync(List<int>.filled(400, 9));

    final oldAccess =
        currentTime.subtract(const Duration(days: 10)).millisecondsSinceEpoch;
    final midAccess =
        currentTime.subtract(const Duration(days: 2)).millisecondsSinceEpoch;
    final newAccess =
        currentTime.subtract(const Duration(hours: 2)).millisecondsSinceEpoch;

    await db.ttsCacheDao.upsert(
      TtsAudioCachesCompanion.insert(
        cacheKey: 'k-old',
        bookId: r1.bookId,
        pageNumber: 1,
        voiceProfileId: 'cloned',
        localAudioPath: aOld.path,
        durationMs: 2500,
        lastAccessedAt: oldAccess,
      ),
    );
    await db.ttsCacheDao.upsert(
      TtsAudioCachesCompanion.insert(
        cacheKey: 'k-mid',
        bookId: r2.bookId,
        pageNumber: 1,
        voiceProfileId: 'cloned',
        localAudioPath: aMid.path,
        durationMs: 2500,
        lastAccessedAt: midAccess,
      ),
    );
    await db.ttsCacheDao.upsert(
      TtsAudioCachesCompanion.insert(
        cacheKey: 'k-new',
        bookId: r3.bookId,
        pageNumber: 1,
        voiceProfileId: 'cloned',
        localAudioPath: aNew.path,
        durationMs: 2500,
        lastAccessedAt: newAccess,
      ),
    );

    // Protect r1? No: protect r2 (active reading book!), quota = 600B PDF & 600B TTS.
    // Should offload oldest unprotected PDFs (r1 & r3 if needed: after r1 offloaded -> 1000B > 600B,
    // r2 skipped because protected, r3 offloaded -> 500B <= 600B) AND evict k-old (expired) + k-new?
    // Wait: k-old evicted -> 800B > 600B; k-mid belongs to protected r2 so skipped -> k-new evicted -> 400B <= 600B!
    final report = await evictionService.enforceQuotas(
      policy: const CacheQuotaPolicy(
        maxTtsCacheBytes: 600,
        ttsMaxAge: Duration(days: 7),
        maxPdfVaultBytes: 600,
      ),
      protectedBookIds: {r2.bookId},
    );

    expect(report.evictedTtsFiles, equals(2));
    expect(report.evictedTtsBytes, equals(800));
    expect(report.offloadedBooks, equals(2));
    expect(report.offloadedPdfBytes, equals(1000));
    expect(report.skippedProtectedBooks, equals(1));

    // Active reading book r2 remains untouched on disk!
    final activeBook = (await db.booksDao.findById(r2.bookId))!;
    expect(activeBook.isDownloaded, isTrue);
    expect(await File(activeBook.localPdfPath!).exists(), isTrue);
    expect(await aMid.exists(), isTrue);
    expect(await db.ttsCacheDao.findByKey('k-mid'), isNotNull);

    // Manual clear excluding active book leaves protected items intact and clears others.
    await db.ttsCacheDao.upsert(
      TtsAudioCachesCompanion.insert(
        cacheKey: 'k-extra',
        bookId: r3.bookId,
        pageNumber: 2,
        voiceProfileId: 'cloned',
        localAudioPath: (File(p.join(ttsDir.path, 'extra.mp3'))
              ..writeAsBytesSync(List<int>.filled(128, 3)))
            .path,
        durationMs: 1000,
        lastAccessedAt: newAccess,
      ),
    );
    final manualClear =
        await evictionService.clearTtsCache(protectedBookIds: {r2.bookId});
    expect(manualClear.evictedTtsFiles, equals(1));
    expect(manualClear.evictedTtsBytes, equals(128));
    expect(await aMid.exists(), isTrue);
  });
}

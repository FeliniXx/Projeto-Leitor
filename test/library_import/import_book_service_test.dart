import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/storage/file_vault.dart';
import 'package:projeto_leitor/features/library_import/application/import_book_service.dart';
import 'package:projeto_leitor/features/library_import/domain/pdf_metadata_extractor.dart';

class _FakePdfMetadataExtractor implements PdfMetadataExtractor {
  @override
  Future<ExtractedPdfMetadata> extract({
    required String pdfPath,
    required String fallbackFileName,
    required String fileHash,
  }) async {
    return ExtractedPdfMetadata(
      title: 'Livro Teste',
      author: 'Autor Teste',
      pageCount: 250,
      spineColorHex: '#2F5249',
      coverPngBytes: Uint8List.fromList([137, 80, 78, 71]),
    );
  }
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late ImportBookService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('import_service_test_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = ImportBookService(
      booksDao: db.booksDao,
      fileVault: FileVault(rootDirectoryProvider: () async => tempDir),
      metadataExtractor: _FakePdfMetadataExtractor(),
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('imports new PDF once and deduplicates identical SHA-256 content',
      () async {
    final pdfA = File('${tempDir.path}/a.pdf');
    final pdfB = File('${tempDir.path}/b_copy.pdf');
    await pdfA.writeAsBytes([10, 20, 30, 40]);
    await pdfB.writeAsBytes([10, 20, 30, 40]);

    final first = await service.importLocalPdf(pdfA);
    expect(first.wasDuplicate, isFalse);

    final second = await service.importLocalPdf(pdfB);
    expect(second.wasDuplicate, isTrue);
    expect(second.bookId, equals(first.bookId));

    final allBooks = await db.select(db.books).get();
    expect(allBooks, hasLength(1));
    expect(allBooks.first.coverImagePath, isNotNull);
  });

  test('serializes concurrent imports of identical file without race failure',
      () async {
    final pdf = File('${tempDir.path}/concurrent.pdf');
    await pdf.writeAsBytes([99, 88, 77, 66]);

    final results = await Future.wait([
      service.importLocalPdf(pdf),
      service.importLocalPdf(pdf),
    ]);

    final nonDuplicates = results.where((r) => !r.wasDuplicate).toList();
    final duplicates = results.where((r) => r.wasDuplicate).toList();
    expect(nonDuplicates, hasLength(1));
    expect(duplicates, hasLength(1));
    expect(results[0].bookId, equals(results[1].bookId));

    final allBooks = await db.select(db.books).get();
    expect(allBooks, hasLength(1));
  });
}

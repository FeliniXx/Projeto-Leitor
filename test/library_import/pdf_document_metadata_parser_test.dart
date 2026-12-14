import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/core/storage/file_vault.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/book_actions_sheet.dart';
import 'package:projeto_leitor/features/library_import/application/import_book_service.dart';
import 'package:projeto_leitor/features/library_import/domain/pdf_document_metadata_parser.dart';
import 'package:projeto_leitor/features/library_import/domain/pdf_metadata_extractor.dart';

class _FakeReanalyzeExtractor implements PdfMetadataExtractor {
  @override
  Future<ExtractedPdfMetadata> extract({
    required String pdfPath,
    required String fallbackFileName,
    required String fileHash,
  }) async {
    final parsed = PdfDocumentMetadataParser.resolve(
      fallbackFileName: fallbackFileName,
      frontPagesText: const [
        'MARSILI, Ítalo, 1983-\nO Chapéu do Mago\nSão Paulo : Editora, 2024.',
      ],
    );
    return ExtractedPdfMetadata(
      title: parsed.title,
      author: parsed.author,
      pageCount: 283,
      spineColorHex: '#203048',
    );
  }
}

void main() {
  group('PdfDocumentMetadataParser (#6)', () {
    test('parses PDF /Info dictionary, UTF-16BE hex strings, and XMP metadata',
        () {
      const infoRaw = '''
%PDF-1.7
1 0 obj
<<
/Title (O Chap\\(e\\)u do Mago)
/Author (Italo Marsili)
>>
endobj
''';
      final infoParsed = PdfDocumentMetadataParser.parseBinaryHeaderAndTrailer(
        Uint8List.fromList(latin1.encode(infoRaw)),
      );
      expect(infoParsed.title, 'O Chap(e)u do Mago');
      expect(infoParsed.author, 'Italo Marsili');

      // UTF-16BE BOM hex string (<FEFF004B0061006E0074> -> "Kant")
      const hexInfoRaw = '/Author <FEFF0049006D006D0061006E00750065006C0020004B0061006E0074>';
      final hexParsed = PdfDocumentMetadataParser.parseBinaryHeaderAndTrailer(
        Uint8List.fromList(latin1.encode(hexInfoRaw)),
      );
      expect(hexParsed.author, 'Immanuel Kant');

      const xmpRaw = '''
<x:xmpmeta>
  <rdf:RDF>
    <dc:title><rdf:Alt><rdf:li xml:lang="x-default">A Divina Comédia</rdf:li></rdf:Alt></dc:title>
    <dc:creator><rdf:Seq><rdf:li>Dante Alighieri &amp; Notas</rdf:li></rdf:Seq></dc:creator>
  </rdf:RDF>
</x:xmpmeta>
''';
      final xmpParsed = PdfDocumentMetadataParser.parseBinaryHeaderAndTrailer(
        Uint8List.fromList(utf8.encode(xmpRaw)),
      );
      expect(xmpParsed.title, 'A Divina Comédia');
      expect(xmpParsed.author, 'Dante Alighieri & Notas');
    });

    test('rejects software/tool names in metadata', () {
      const junkRaw = '/Title (Untitled) /Author (Microsoft Word)';
      final parsed = PdfDocumentMetadataParser.parseBinaryHeaderAndTrailer(
        Uint8List.fromList(latin1.encode(junkRaw)),
      );
      expect(parsed.title, isNull);
      expect(parsed.author, isNull);
    });

    test('extracts author from Brazilian CIP ficha catalografica and cover text',
        () {
      final cip = PdfDocumentMetadataParser.parseFrontMatterText(const [
        'O CHAPÉU DO MAGO',
        'Dados Internacionais de Catalogação na Publicação (CIP)\n'
            'MARSILI, Ítalo, 1983-\n'
            'O chapéu do mago / Ítalo Marsili. — São Paulo : 2024.',
      ]);
      expect(cip.author, 'Ítalo Marsili');

      final explicit = PdfDocumentMetadataParser.parseFrontMatterText(const [
        'Tratado de Psicopatologia\nPor Nelson Pires\nEditora Sul',
      ]);
      expect(explicit.author, 'Nelson Pires');
    });

    test('cleans forwarded email filenames and resolves combined identity', () {
      final fileIdentity = PdfDocumentMetadataParser.parseFileName(
        'Enviando por email Chapeu do mago  Italo Marsili.pdf',
      );
      expect(fileIdentity.title, 'Chapeu do mago');
      expect(fileIdentity.author, 'Italo Marsili');

      final dashIdentity = PdfDocumentMetadataParser.parseFileName(
        'Fwd: Ética a Nicômaco - Aristóteles (z-lib.org).pdf',
      );
      expect(dashIdentity.title, 'Ética a Nicômaco');
      expect(dashIdentity.author, 'Aristóteles'.replaceAll('', ''));

      final resolved = PdfDocumentMetadataParser.resolve(
        fallbackFileName: 'Enviando por email Chapeu do mago  Italo Marsili.pdf',
        rawHeaderBytes: Uint8List.fromList(
          latin1.encode('/Title (O Chapéu do Mago) /Author (Microsoft Word)'),
        ),
        frontPagesText: const [
          'MARSILI, Ítalo, 1983-\nO Chapéu do Mago',
        ],
      );
      expect(resolved.title, 'O Chapéu do Mago');
      expect(resolved.author, 'Ítalo Marsili');
    });
  });

  group('BooksDao, ImportBookService.reanalyze & BookActionsSheet (#6)', () {
    late AppDatabase db;
    late Directory tempDir;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('s3_meta_');
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('reanalyzeAllBooksMetadata updates missing author and dirty email title',
        () async {
      final pdfFile = File('${tempDir.path}/sample.pdf');
      await pdfFile.writeAsBytes([1, 2, 3, 4]);
      final now = DateTime.now().millisecondsSinceEpoch;

      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-dirty',
          title: 'Enviando por email Chapeu do mago  Italo Marsili',
          author: const Value(null),
          fileHash: 'hash-dirty-1',
          localPdfPath: Value(pdfFile.path),
          spineColorHex: '#203048',
          pageCount: const Value(283),
          addedAt: now,
          updatedAt: now,
        ),
      );

      final service = ImportBookService(
        booksDao: db.booksDao,
        fileVault: FileVault(rootDirectoryProvider: () async => tempDir),
        metadataExtractor: _FakeReanalyzeExtractor(),
      );

      final updatedCount = await service.reanalyzeAllBooksMetadata();
      expect(updatedCount, 1);

      final updatedBook = await db.booksDao.findById('book-dirty');
      expect(updatedBook?.title, 'O Chapéu do Mago');
      expect(updatedBook?.author, 'Ítalo Marsili');
    });

    testWidgets('BookActionsSheet allows editing book title and author',
        (tester) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-edit',
          title: 'Livro Sem Nome',
          fileHash: 'hash-edit-1',
          spineColorHex: '#554433',
          pageCount: const Value(100),
          addedAt: now,
          updatedAt: now,
        ),
      );
      final book = (await db.booksDao.findById('book-edit'))!;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: BookActionsSheet(
                item: BookWithProgress(book: book, progress: null),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('action-edit-metadata')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.enterText(
        find.byKey(const ValueKey('field-book-title')),
        'Confissões',
      );
      await tester.enterText(
        find.byKey(const ValueKey('field-book-author')),
        'Santo Agostinho',
      );
      await tester.tap(find.byKey(const ValueKey('btn-save-book-metadata')));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();

      final saved = await db.booksDao.findById('book-edit');
      expect(saved?.title, 'Confissões');
      expect(saved?.author, 'Santo Agostinho');
      expect(find.text('Confissões'), findsOneWidget);
      expect(find.text('Santo Agostinho'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
    });
  });
}

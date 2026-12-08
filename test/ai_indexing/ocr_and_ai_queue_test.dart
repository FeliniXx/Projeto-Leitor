import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/core/database/daos/books_dao.dart';
import 'package:projeto_leitor/core/database/tables/tables.dart';
import 'package:projeto_leitor/core/platform/platform_channels.dart';
import 'package:projeto_leitor/core/storage/file_vault.dart';
import 'package:projeto_leitor/features/ai_indexing/application/auto_shelf_service.dart';
import 'package:projeto_leitor/features/ai_indexing/application/book_indexing_pipeline.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/embedding_provider.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/llm_client.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/ocr_text_recognizer.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/text_chunker.dart';
import 'package:projeto_leitor/features/annotations/domain/text_line_index.dart';
import 'package:projeto_leitor/features/bookshelf/presentation/widgets/book_actions_sheet.dart';
import 'package:projeto_leitor/features/curator_search/domain/hybrid_search_engine.dart';
import 'package:projeto_leitor/features/settings/domain/app_settings.dart';
import 'package:projeto_leitor/features/settings/presentation/settings_screen.dart';

class _ConfigurableCloudLlmClient implements LlmClient {
  _ConfigurableCloudLlmClient({required this.returnFromCloud});

  bool returnFromCloud;
  int calls = 0;

  @override
  Future<BookCategorizationResult> categorizeBook(
    BookCategorizationInput input,
  ) async {
    calls++;
    if (!returnFromCloud) {
      return const BookCategorizationResult(
        tags: ['offline_fallback'],
        shelves: [
          ShelfSuggestion(
            shelfId: 'shelf_ai_geral',
            shelfName: 'Estante Geral',
            confidence: 0.6,
          ),
        ],
        summary: 'Fallback offline',
        fromCloud: false,
      );
    }
    return const BookCategorizationResult(
      tags: ['fisica', 'relatividade'],
      shelves: [
        ShelfSuggestion(
          shelfId: 'shelf_ai_ciencias',
          shelfName: 'Ciências & Física',
          confidence: 0.94,
        ),
      ],
      summary: 'Resumo enriquecido via Gemini Nuvem',
      fromCloud: true,
    );
  }

  @override
  Future<CuratorReply> askCurator(CuratorPromptRequest request) async {
    return CuratorReply(
      message: 'OK',
      suggestedFollowUps: const [],
      appliedTone: request.voiceTone,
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
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Nível 15 — OCR on-device & Fila de IA Automática', () {
    test(
        'MethodChannelOcrTextRecognizer parseia payload e OcrPageResult gera TextLineIndex em coords PDF',
        () async {
      const channel = MethodChannel(PlatformChannels.ocr);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'recognizeText');
        return <String, Object?>{
          'text': 'Primeira linha escaneada\nSegunda linha do parágrafo',
          'lines': [
            <String, Object?>{
              'text': 'Primeira linha escaneada',
              'left': 0.1,
              'top': 0.2,
              'right': 0.8,
              'bottom': 0.25,
            },
            <String, Object?>{
              'text': 'Segunda linha do parágrafo',
              'left': 0.1,
              'top': 0.3,
              'right': 0.85,
              'bottom': 0.35,
            },
          ],
        };
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      const recognizer = MethodChannelOcrTextRecognizer();
      final result = await recognizer.recognizePngBytes(Uint8List.fromList([1, 2, 3]));
      expect(result.lines, hasLength(2));
      expect(result.fullText, contains('Primeira linha escaneada'));

      // Page 600x800: top=0.2 -> pdfTop = 640, bottom=0.25 -> pdfBottom = 600
      final index = result.toTextLineIndex(pageWidth: 600, pageHeight: 800);
      expect(index.lines, hasLength(2));
      final hits = index.hitTest(const TextPoint(240, 620));
      expect(hits, hasLength(1));
      expect(hits.first.text, equals('Primeira linha escaneada'));

      // MissingPluginException returns empty result gracefully.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      final empty = await recognizer.recognizePngBytes(Uint8List.fromList([9]));
      expect(empty.isEmpty, isTrue);
    });

    test(
        'BookIndexingPipeline sinaliza needsOcr quando PDF escaneado tem 0 texto e indexa ao receber OCR',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(() => db.close());

      final now = DateTime.now().millisecondsSinceEpoch;
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-scan-1',
          title: 'Caderno de Física Escaneado',
          author: const Value('Acervo Pessoal'),
          fileHash: 'scan-hash-1',
          spineColorHex: '#5B3A29',
          pageCount: const Value(2),
          addedAt: now,
          updatedAt: now,
        ),
      );

      final autoShelf = AutoShelfService(
        curatorDao: db.curatorDao,
        searchDao: db.searchDao,
        booksDao: db.booksDao,
        llmClient: const OfflineCuratorLlmClient(),
      );
      final pipeline = BookIndexingPipeline(
        searchDao: db.searchDao,
        embeddingProvider: const LocalSemanticEmbeddingProvider(),
        autoShelfService: autoShelf,
        chunker: const TextChunker(targetWords: 120, overlapWords: 20),
      );

      final zeroChunks = await pipeline.indexBookFromPages(
        bookId: 'book-scan-1',
        title: 'Caderno de Física Escaneado',
        author: 'Acervo Pessoal',
        pages: const [
          PageTextEntry(pageNumber: 1, text: ''),
          PageTextEntry(pageNumber: 2, text: '   '),
        ],
      );
      expect(zeroChunks, equals(0));

      final scanBook = (await db.booksDao.watchFilteredBooks(const BookFilter()).first)
          .single
          .book;
      expect(scanBook.indexingStatus, equals(IndexingStatus.needsOcr.storageValue));

      // Re-index after on-device OCR extracts text from those pages
      final indexedChunks = await pipeline.indexBookFromPages(
        bookId: 'book-scan-1',
        title: 'Caderno de Física Escaneado',
        author: 'Acervo Pessoal',
        pages: const [
          PageTextEntry(
            pageNumber: 1,
            text: 'Teoria da relatividade geral, geometria do espaço-tempo e gravitação.',
          ),
          PageTextEntry(
            pageNumber: 2,
            text: 'Equações de campo de Einstein aplicadas a órbitas planetárias.',
          ),
        ],
      );
      expect(indexedChunks, greaterThan(0));

      final reindexedBook =
          (await db.booksDao.watchFilteredBooks(const BookFilter()).first)
              .single
              .book;
      expect(
        reindexedBook.indexingStatus,
        equals(IndexingStatus.localDone.storageValue),
      );

      final search = HybridSearchEngine(
        searchDao: db.searchDao,
        embeddingProvider: const LocalSemanticEmbeddingProvider(),
      );
      final results = await search.search('relatividade espaço-tempo');
      expect(results, isNotEmpty);
      expect(results.first.bookId, equals('book-scan-1'));
    });

    test(
        'AutoShelfService.processPendingEnrichmentQueueAsync respeita offline/fallback e drena em lote na nuvem',
        () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(() => db.close());

      final now = DateTime.now().millisecondsSinceEpoch;
      await db.booksDao.insertImportedBook(
        book: BooksCompanion.insert(
          id: 'book-queue-1',
          title: 'Cosmologia Moderna',
          fileHash: 'hash-queue-1',
          spineColorHex: '#324A6D',
          addedAt: now,
          updatedAt: now,
        ),
      );
      await db.curatorDao.enqueueAiEnrichment('book-queue-1');

      // 1. Offline client never strips pending queue items
      final offlineService = AutoShelfService(
        curatorDao: db.curatorDao,
        searchDao: db.searchDao,
        booksDao: db.booksDao,
        llmClient: const OfflineCuratorLlmClient(),
      );
      expect(offlineService.hasCloudLlm, isFalse);
      expect(
        await offlineService.processPendingEnrichmentQueueAsync(
          isOnline: () async => true,
        ),
        equals(0),
      );
      expect(await db.curatorDao.getPendingAiEnrichments(), hasLength(1));

      // 2. Cloud client returning fallback keeps item queued and bumps retryCount
      final cloudClient = _ConfigurableCloudLlmClient(returnFromCloud: false);
      final cloudService = AutoShelfService(
        curatorDao: db.curatorDao,
        searchDao: db.searchDao,
        booksDao: db.booksDao,
        llmClient: cloudClient,
      );
      expect(cloudService.hasCloudLlm, isTrue);

      final countStream = db.curatorDao.watchPendingAiEnrichmentCount();
      expect(await countStream.first, equals(1));

      final failedPass = await cloudService.processPendingEnrichmentQueueAsync(
        isOnline: () async => true,
      );
      expect(failedPass, equals(0));
      final stillPending = await db.curatorDao.getPendingAiEnrichments();
      expect(stillPending, hasLength(1));
      expect(stillPending.single.retryCount, equals(1));

      // 3. When cloud succeeds, item is drained and book becomes aiDone
      cloudClient.returnFromCloud = true;
      final drained = await cloudService.processPendingEnrichmentQueueAsync(
        isOnline: () async => true,
      );
      expect(drained, equals(1));
      expect(await countStream.first, equals(0));

      final updatedBook =
          (await db.booksDao.watchFilteredBooks(const BookFilter()).first)
              .single
              .book;
      expect(updatedBook.indexingStatus, equals(IndexingStatus.aiDone.storageValue));
      expect(updatedBook.aiSummary, equals('Resumo enriquecido via Gemini Nuvem'));
    });

    testWidgets(
        'BookActionsSheet exibe ação OCR offline e dispara callback onRunOcr',
        (tester) async {
      late Directory tempDir;
      late AppDatabase db;
      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('leitor_m15_sheet_');
        db = AppDatabase.forTesting(NativeDatabase.memory());
        final now = DateTime.now().millisecondsSinceEpoch;
        await db.booksDao.insertImportedBook(
          book: BooksCompanion.insert(
            id: 'book-ui-1',
            title: 'Manuscrito Antigo Escaneado',
            fileHash: 'hash-ui-1',
            spineColorHex: '#5B3A29',
            indexingStatus: Value(IndexingStatus.needsOcr.storageValue),
            isDownloaded: const Value(true),
            localPdfPath: Value('${tempDir.path}/dummy.pdf'),
            addedAt: now,
            updatedAt: now,
          ),
        );
      });
      addTearDown(() async {
        await tester.runAsync(() async {
          if (tempDir.existsSync()) {
            await tempDir.delete(recursive: true);
          }
        });
      });

      final item = await tester.runAsync(
        () async =>
            (await db.booksDao.watchFilteredBooks(const BookFilter()).first)
                .single,
      );
      var ocrCallbackCalls = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            fileVaultProvider.overrideWithValue(
              FileVault(rootDirectoryProvider: () async => tempDir),
            ),
            appSettingsStoreProvider.overrideWithValue(
              FileAppSettingsStore(directoryProvider: () async => tempDir),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: BookActionsSheet(
                item: item!,
                onRunOcr: (_) async {
                  ocrCallbackCalls++;
                },
              ),
            ),
          ),
        ),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('action-run-ocr')),
      );
      expect(
        find.text('PDF escaneado detectado — extrair texto offline'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('action-run-ocr')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(ocrCallbackCalls, equals(1));

      await _teardownDriftWidget(tester, db);
    });

    testWidgets(
        'SettingsScreen exibe pendência da fila IA e drena manualmente ao acionar botão',
        (tester) async {
      late Directory tempDir;
      late AppDatabase db;
      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('leitor_m15_settings_');
        db = AppDatabase.forTesting(NativeDatabase.memory());
        final now = DateTime.now().millisecondsSinceEpoch;
        await db.booksDao.insertImportedBook(
          book: BooksCompanion.insert(
            id: 'book-ui-2',
            title: 'Tratado de Óptica',
            fileHash: 'hash-ui-2',
            spineColorHex: '#324A6D',
            addedAt: now,
            updatedAt: now,
          ),
        );
        await db.curatorDao.enqueueAiEnrichment('book-ui-2');
      });
      addTearDown(() async {
        await tester.runAsync(() async {
          if (tempDir.existsSync()) {
            await tempDir.delete(recursive: true);
          }
        });
      });

      final cloudClient = _ConfigurableCloudLlmClient(returnFromCloud: true);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            fileVaultProvider.overrideWithValue(
              FileVault(rootDirectoryProvider: () async => tempDir),
            ),
            appSettingsStoreProvider.overrideWithValue(
              FileAppSettingsStore(directoryProvider: () async => tempDir),
            ),
            llmClientProvider.overrideWithValue(cloudClient),
            networkProbeProvider.overrideWithValue(() async => true),
          ],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );

      await _pumpUntilFound(
        tester,
        find.text('Fila de enriquecimento IA: 1 pendente'),
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('btn-drain-ai-queue')),
        300,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('btn-drain-ai-queue')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('btn-drain-ai-queue')));
      await _pumpUntilFound(
        tester,
        find.text('1 livro(s) enriquecido(s) com sucesso.'),
      );
      expect(
        find.text('Fila de enriquecimento IA: 0 pendentes'),
        findsOneWidget,
      );

      await _teardownDriftWidget(tester, db);
    });
  });
}

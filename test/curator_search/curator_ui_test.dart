import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/di/core_providers.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/features/ai_indexing/application/auto_shelf_service.dart';
import 'package:projeto_leitor/features/ai_indexing/application/book_indexing_pipeline.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/embedding_provider.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/llm_client.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/text_chunker.dart';
import 'package:projeto_leitor/features/curator_search/domain/curator_avatar_config.dart';
import 'package:projeto_leitor/features/curator_search/presentation/curator_customization_screen.dart';
import 'package:projeto_leitor/features/curator_search/presentation/curator_search_screen.dart';

class _SpyLlmClient extends OfflineCuratorLlmClient {
  int askCount = 0;

  @override
  Future<CuratorReply> askCurator(CuratorPromptRequest request) {
    askCount++;
    return super.askCurator(request);
  }
}

void main() {
  late AppDatabase db;
  late _SpyLlmClient spyLlm;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    spyLlm = _SpyLlmClient();

    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'b-ui',
        title: 'Arquitetura Modular',
        fileHash: 'h-ui',
        spineColorHex: '#2F5249',
        pageCount: const Value(30),
        addedAt: now,
        updatedAt: now,
      ),
    );
    final pipeline = BookIndexingPipeline(
      searchDao: db.searchDao,
      embeddingProvider: const LocalSemanticEmbeddingProvider(),
      autoShelfService: AutoShelfService(
        curatorDao: db.curatorDao,
        searchDao: db.searchDao,
        booksDao: db.booksDao,
        llmClient: spyLlm,
      ),
    );
    await pipeline.indexBookFromPages(
      bookId: 'b-ui',
      title: 'Arquitetura Modular',
      pages: const [
        PageTextEntry(
          pageNumber: 14,
          chapterTitle: 'Isolates',
          text:
              'Isolates mantêm animações da interface fluidas durante indexação de PDF.',
        ),
      ],
    );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('CuratorSearchScreen debounces 300ms and navigates on hit tap',
      (tester) async {
    int? openedPage;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          llmClientProvider.overrideWithValue(spyLlm),
        ],
        child: MaterialApp(
          home: CuratorSearchScreen(
            onOpenBookPage: (_, page) async => openedPage = page,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();

    final initialCalls = spyLlm.askCount;

    await tester.enterText(find.byType(TextField), 'isolates');
    await tester.pump(const Duration(milliseconds: 150));
    // Debounce must prevent API call before 300 ms
    expect(spyLlm.askCount, equals(initialCalls));

    await tester.pump(const Duration(milliseconds: 220));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump();

    expect(spyLlm.askCount, greaterThan(initialCalls));
    expect(find.text('Arquitetura Modular'), findsOneWidget);
    expect(find.text('p. 14'), findsOneWidget);

    await tester.tap(find.text('Arquitetura Modular'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
    expect(openedPage, equals(14));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('CuratorCustomizationScreen saves physiognomy and voice tone',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const MaterialApp(
          home: CuratorCustomizationScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();

    expect(find.text('Personagem da abertura'), findsOneWidget);
    await tester.tap(find.byKey(const Key('character-librarian')));
    await tester.enterText(find.byType(TextField), 'Sr. Clipe');
    await tester.scrollUntilVisible(
      find.text('Clipe'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Clipe'));
    await tester.scrollUntilVisible(
      find.text('Monóculo'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Monóculo'));
    for (var i = 0; i < 6 && find.text('Socrático').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pump();
    }
    await tester.tap(find.text('Socrático'));
    await tester.pump();

    await tester.tap(find.text('Salvar'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump();

    final saved = await db.curatorDao.getProfile();
    expect(saved?.name, 'Sr. Clipe');
    expect(saved?.voiceTone, 'socratic');
    final cfg = CuratorAvatarConfig.fromJsonString(saved!.avatarConfigJson);
    expect(cfg.body, CuratorBodyStyle.clip);
    expect(cfg.glasses, CuratorGlassesStyle.monocle);
    expect(cfg.character, CuratorCharacter.librarian);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}

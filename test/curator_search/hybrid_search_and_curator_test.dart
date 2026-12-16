import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/features/ai_indexing/application/auto_shelf_service.dart';
import 'package:projeto_leitor/features/ai_indexing/application/book_indexing_pipeline.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/embedding_provider.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/llm_client.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/text_chunker.dart';
import 'package:projeto_leitor/features/curator_search/domain/curator_avatar_config.dart';
import 'package:projeto_leitor/features/curator_search/domain/hybrid_search_engine.dart';

void main() {
  late AppDatabase db;
  late BookIndexingPipeline pipeline;
  late HybridSearchEngine searchEngine;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    const embedder = LocalSemanticEmbeddingProvider();
    const llm = OfflineCuratorLlmClient();
    final autoShelf = AutoShelfService(
      curatorDao: db.curatorDao,
      searchDao: db.searchDao,
      booksDao: db.booksDao,
      llmClient: llm,
    );
    pipeline = BookIndexingPipeline(
      searchDao: db.searchDao,
      embeddingProvider: embedder,
      autoShelfService: autoShelf,
      chunker: const TextChunker(targetWords: 60, overlapWords: 10),
    );
    searchEngine = HybridSearchEngine(
      searchDao: db.searchDao,
      embeddingProvider: embedder,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('hybrid search returns relevant passage offline even without exact words',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'b-tech',
        title: 'Guia de Persistência Local',
        fileHash: 'h-tech',
        spineColorHex: '#2B5B84',
        pageCount: const Value(20),
        addedAt: now,
        updatedAt: now,
      ),
    );
    await db.booksDao.insertImportedBook(
      book: BooksCompanion.insert(
        id: 'b-lit',
        title: 'Contos da Montanha',
        fileHash: 'h-lit',
        spineColorHex: '#7F3F2B',
        pageCount: const Value(20),
        addedAt: now,
        updatedAt: now,
      ),
    );

    await pipeline.indexBookFromPages(
      bookId: 'b-tech',
      title: 'Guia de Persistência Local',
      pages: const [
        PageTextEntry(
          pageNumber: 7,
          chapterTitle: 'Armazenamento',
          text:
              'A camada sqlite mantém cache e persistência local no modo desconectado com segurança.',
        ),
      ],
    );
    await pipeline.indexBookFromPages(
      bookId: 'b-lit',
      title: 'Contos da Montanha',
      pages: const [
        PageTextEntry(
          pageNumber: 3,
          chapterTitle: 'Prólogo',
          text:
              'Os personagens da narrativa caminhavam pela aventura literária entre poesias antigas.',
        ),
      ],
    );

    // Query intentionally uses NO shared words ("armazenamento sem internet")
    final semanticHits = await searchEngine.search('armazenamento sem internet');
    expect(semanticHits, isNotEmpty);
    expect(semanticHits.first.bookId, 'b-tech');
    expect(semanticHits.first.pageNumber, 7);

    // Exact lexical query produces hybrid RRF match
    final hybridHits = await searchEngine.search('sqlite persistência');
    expect(hybridHits, isNotEmpty);
    expect(hybridHits.first.isHybridMatch, isTrue);
  });

  test('CuratorPromptSanitizer strips local paths, SHA-256 hashes, and API keys',
      () {
    final sanitized = CuratorPromptSanitizer.buildCuratorPromptPayload(
      const CuratorPromptRequest(
        query: 'buscar C:\\Users\\pedro\\secret.pdf AIzaSyA12345678901234567890',
        curatorName: 'Coruja',
        voiceTone: CuratorVoiceTone.academic,
        snippets: [
          CuratorSnippetContext(
            bookTitle: 'Livro A',
            pageNumber: 12,
            snippet:
                'Hash aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa em /data/user/0/app/doc.pdf',
          ),
        ],
      ),
    );

    expect(sanitized, isNot(contains(r'C:\Users\pedro')));
    expect(sanitized, isNot(contains('AIzaSyA')));
    expect(sanitized, isNot(contains('/data/user/0/app/doc.pdf')));
    expect(sanitized, isNot(contains('a' * 64)));
    expect(sanitized, contains('academic'));
  });

  test('Curator applies configured voice_tone and persists avatar config JSON',
      () async {
    const customConfig = CuratorAvatarConfig(
      character: CuratorCharacter.bookseller,
    );
    await db.curatorDao.updateProfile(
      name: 'Clipe Sábio',
      avatarConfigJson: customConfig.toJsonString(),
      voiceTone: CuratorVoiceTone.socratic.storageValue,
    );

    final loaded = await db.curatorDao.getProfile();
    expect(loaded?.name, 'Clipe Sábio');
    expect(loaded?.voiceTone, 'socratic');
    final parsedConfig = CuratorAvatarConfig.fromJsonString(loaded!.avatarConfigJson);
    expect(parsedConfig.character, CuratorCharacter.bookseller);
    // Profiles saved with the old drawn avatar still load.
    expect(
      CuratorAvatarConfig.fromJsonString(
        '{"body":"owl","glasses":"monocle","accent":"#2B5B84"}',
      ),
      const CuratorAvatarConfig(),
    );

    const llm = OfflineCuratorLlmClient();
    final reply = await llm.askCurator(
      CuratorPromptRequest(
        query: 'arquitetura',
        curatorName: loaded.name,
        voiceTone: CuratorVoiceTone.fromStorage(loaded.voiceTone),
        snippets: const [
          CuratorSnippetContext(
            bookTitle: 'Arquitetura Limpa',
            pageNumber: 42,
            snippet: 'Camadas desacopladas facilitam testes.',
          ),
        ],
      ),
    );
    expect(reply.appliedTone, CuratorVoiceTone.socratic);
    expect(reply.message, contains('?'));
  });
}

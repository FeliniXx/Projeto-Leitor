import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/embedding_provider.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/text_chunker.dart';

void main() {
  group('TextChunker', () {
    test('chunks pages with configurable word overlap and respects chapter splits', () {
      const chunker = TextChunker(targetWords: 20, overlapWords: 5);
      final pages = [
        PageTextEntry(
          pageNumber: 1,
          chapterTitle: 'Capítulo 1',
          text: List.generate(30, (i) => 'palavra$i').join(' '),
        ),
        PageTextEntry(
          pageNumber: 2,
          chapterTitle: 'Capítulo 2',
          text: List.generate(18, (i) => 'tema$i').join(' '),
        ),
      ];

      final chunks = chunker.chunkPages(pages);
      expect(chunks.length, greaterThanOrEqualTo(2));
      expect(chunks.first.chapterTitle, 'Capítulo 1');
      expect(chunks.last.chapterTitle, 'Capítulo 2');
    });

    test('handles 300-page synthetic book efficiently', () {
      const chunker = TextChunker(targetWords: 120, overlapWords: 20);
      final pages = List.generate(
        300,
        (i) => PageTextEntry(
          pageNumber: i + 1,
          chapterTitle: 'Cap ${(i ~/ 30) + 1}',
          text: List.generate(
            90,
            (w) => 'pagina_${i}_termo_$w arquitetura persistencia',
          ).join(' '),
        ),
      );

      final chunks = chunker.chunkPages(pages);
      expect(chunks.length, greaterThan(300));
      expect(chunks.first.pageNumber, 1);
      expect(chunks.last.pageNumber, greaterThan(200));
    });
  });

  group('LocalSemanticEmbeddingProvider & VectorCodec', () {
    const embedder = LocalSemanticEmbeddingProvider();

    test('produces L2-normalized 384-dim Float32List and roundtrips bytes', () async {
      final vec = await embedder.embed('Arquitetura limpa e banco SQLite offline');
      expect(vec.length, 384);
      expect(VectorCodec.dotProduct(vec, vec), closeTo(1.0, 1e-4));

      final bytes = VectorCodec.toBytes(vec);
      expect(bytes.lengthInBytes, 384 * 4);
      final restored = VectorCodec.fromBytes(bytes);
      expect(VectorCodec.dotProduct(vec, restored), closeTo(1.0, 1e-5));
    });

    test('finds semantic similarity without exact lexical overlap', () async {
      // Query has ZERO shared exact words with the target passage!
      final query = await embedder.embed('armazenamento sem internet');
      final related = await embedder.embed(
        'persistência local em banco SQLite no modo desconectado',
      );
      final unrelated = await embedder.embed(
        'poesia romantica de dragoes medievais no castelo',
      );

      final simRelated = VectorCodec.dotProduct(query, related);
      final simUnrelated = VectorCodec.dotProduct(query, unrelated);
      expect(simRelated, greaterThan(0.35));
      expect(simRelated, greaterThan(simUnrelated + 0.2));
    });
  });
}

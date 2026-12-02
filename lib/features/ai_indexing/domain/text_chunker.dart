/// Plain text extracted for a single PDF page prior to Isolate chunking.
class PageTextEntry {
  const PageTextEntry({
    required this.pageNumber,
    required this.text,
    this.chapterTitle,
  });

  final int pageNumber;
  final String text;
  final String? chapterTitle;
}

/// Chunk produced by [TextChunker] ready for embedding and SQLite FTS5 indexing.
class ChunkDraft {
  const ChunkDraft({
    required this.pageNumber,
    required this.chapterTitle,
    required this.chunkIndex,
    required this.content,
  });

  final int pageNumber;
  final String? chapterTitle;
  final int chunkIndex;
  final String content;
}

/// Sentence/word-boundary chunker with configurable sliding overlap.
///
/// Pure Dart and safe for execution inside `Isolate.run`.
class TextChunker {
  const TextChunker({
    this.targetWords = 360,
    this.overlapWords = 60,
  });

  /// Target word count per chunk (~1800–2400 characters).
  final int targetWords;

  /// Words carried over from the tail of chunk `N` to the start of chunk `N+1`.
  final int overlapWords;

  List<ChunkDraft> chunkPages(List<PageTextEntry> pages) {
    final chunks = <ChunkDraft>[];
    final currentWords = <String>[];
    var currentStartPage = 1;
    String? currentChapter;
    var chunkIndex = 0;

    void flushChunk() {
      if (currentWords.isEmpty) return;
      chunks.add(
        ChunkDraft(
          pageNumber: currentStartPage,
          chapterTitle: currentChapter,
          chunkIndex: chunkIndex++,
          content: currentWords.join(' '),
        ),
      );
      if (overlapWords > 0 && currentWords.length > overlapWords) {
        final tail = currentWords.sublist(currentWords.length - overlapWords);
        currentWords
          ..clear()
          ..addAll(tail);
      } else {
        currentWords.clear();
      }
    }

    for (final page in pages) {
      final normalized = page.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (normalized.isEmpty) continue;

      final words = normalized.split(' ');
      if (currentWords.isEmpty) {
        currentStartPage = page.pageNumber;
        currentChapter = page.chapterTitle;
      } else if (page.chapterTitle != null &&
          page.chapterTitle != currentChapter &&
          currentWords.length >= targetWords ~/ 2) {
        // Respect chapter boundaries once chunk has reasonable density.
        flushChunk();
        currentWords.clear(); // No cross-chapter overlap bleed.
        currentStartPage = page.pageNumber;
        currentChapter = page.chapterTitle;
      }

      for (final word in words) {
        if (currentWords.isEmpty) {
          currentStartPage = page.pageNumber;
          currentChapter = page.chapterTitle;
        }
        currentWords.add(word);
        if (currentWords.length >= targetWords) {
          flushChunk();
          if (currentWords.isNotEmpty) {
            currentStartPage = page.pageNumber;
          }
        }
      }
    }

    if (currentWords.isNotEmpty) {
      chunks.add(
        ChunkDraft(
          pageNumber: currentStartPage,
          chapterTitle: currentChapter,
          chunkIndex: chunkIndex,
          content: currentWords.join(' '),
        ),
      );
    }

    return chunks;
  }
}

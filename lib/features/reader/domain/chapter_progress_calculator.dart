/// Flattened PDF outline node used to compute remaining chapter pages without
/// coupling domain logic to `pdfrx`.
class ChapterOutlineEntry {
  const ChapterOutlineEntry({
    required this.title,
    required this.startPage,
    this.depth = 0,
  });

  final String title;
  final int startPage;
  final int depth;
}

/// Reading progress within the chapter enclosing `currentPage`.
class ChapterProgress {
  const ChapterProgress({
    required this.chapterTitle,
    required this.chapterStartPage,
    required this.chapterEndPage,
    required this.currentPage,
  });

  final String chapterTitle;
  final int chapterStartPage;
  final int chapterEndPage;
  final int currentPage;

  int get totalChapterPages =>
      (chapterEndPage - chapterStartPage + 1).clamp(1, 999999);

  int get pagesRemainingInChapter =>
      (chapterEndPage - currentPage).clamp(0, totalChapterPages);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChapterProgress &&
        other.chapterTitle == chapterTitle &&
        other.chapterStartPage == chapterStartPage &&
        other.chapterEndPage == chapterEndPage &&
        other.currentPage == currentPage;
  }

  @override
  int get hashCode => Object.hash(
        chapterTitle,
        chapterStartPage,
        chapterEndPage,
        currentPage,
      );
}

/// Computes remaining pages in the active chapter from an extracted TOC.
class ChapterProgressCalculator {
  const ChapterProgressCalculator._();

  static ChapterProgress? forPage({
    required int currentPage,
    required int totalPages,
    required List<ChapterOutlineEntry> outline,
  }) {
    if (totalPages <= 0 || outline.isEmpty) return null;
    final clampedPage = currentPage.clamp(1, totalPages);

    final valid = outline
        .where((e) => e.startPage >= 1 && e.startPage <= totalPages)
        .toList(growable: false)
      ..sort((a, b) => a.startPage.compareTo(b.startPage));
    if (valid.isEmpty) return null;

    ChapterOutlineEntry? currentChapter;
    for (final entry in valid) {
      if (entry.startPage <= clampedPage) {
        currentChapter = entry;
      } else {
        break;
      }
    }
    if (currentChapter == null) return null;

    var endPage = totalPages;
    for (final entry in valid) {
      if (entry.startPage > currentChapter.startPage) {
        endPage = (entry.startPage - 1).clamp(
          currentChapter.startPage,
          totalPages,
        );
        break;
      }
    }

    return ChapterProgress(
      chapterTitle: currentChapter.title,
      chapterStartPage: currentChapter.startPage,
      chapterEndPage: endPage,
      currentPage: clampedPage,
    );
  }
}

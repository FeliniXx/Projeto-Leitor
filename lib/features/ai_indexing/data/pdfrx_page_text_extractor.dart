import 'package:pdfrx/pdfrx.dart';

import '../application/book_indexing_pipeline.dart';
import '../domain/text_chunker.dart';

/// Extracts page-by-page plain text and chapter titles from a local PDF file.
class PdfrxPageTextExtractor implements PdfPageTextExtractor {
  const PdfrxPageTextExtractor();

  @override
  Future<List<PageTextEntry>> extractPages(String pdfPath) async {
    final document = await PdfDocument.openFile(pdfPath);
    try {
      final outline = await document.loadOutline();
      final pageToChapter = _mapOutlineToPages(outline);
      final pages = <PageTextEntry>[];
      String? currentChapter;

      for (final page in document.pages) {
        if (pageToChapter.containsKey(page.pageNumber)) {
          currentChapter = pageToChapter[page.pageNumber];
        }
        final pageText = await page.loadText();
        pages.add(
          PageTextEntry(
            pageNumber: page.pageNumber,
            text: pageText?.fullText ?? '',
            chapterTitle: currentChapter,
          ),
        );
      }
      return pages;
    } finally {
      await document.dispose();
    }
  }

  Map<int, String> _mapOutlineToPages(List<PdfOutlineNode> nodes) {
    final map = <int, String>{};
    void walk(List<PdfOutlineNode> items) {
      for (final node in items) {
        final destPage = node.dest?.pageNumber;
        if (destPage != null && node.title.trim().isNotEmpty) {
          map.putIfAbsent(destPage, () => node.title.trim());
        }
        if (node.children.isNotEmpty) {
          walk(node.children);
        }
      }
    }

    walk(nodes);
    return map;
  }
}

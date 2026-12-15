import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/features/curator_search/domain/hybrid_search_engine.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/reader_navigation_sheet.dart';

SearchHit _hit(int page) => SearchHit(
      chunkId: page,
      bookId: 'a',
      bookTitle: 'Livro',
      bookAuthor: null,
      coverImagePath: null,
      pageNumber: page,
      chapterTitle: 'Capítulo',
      snippet: 'trecho da página $page',
      rrfScore: 1,
    );

void main() {
  testWidgets('searches the book, jumps to a hit and explains empty results',
      (tester) async {
    final queries = <String>[];
    int? selected;
    Future<List<SearchHit>> search(String query) async {
      queries.add(query);
      return query == 'mar' ? [_hit(12), _hit(40)] : const [];
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => ReaderNavigationSheet(
                  bookId: 'a',
                  toc: const Text('sumário'),
                  onSelectBookmarkPage: (_) {},
                  onSelectAnnotationPage: (_) {},
                  onSearch: search,
                  onSelectSearchPage: (page) => selected = page,
                  searchNotice: ReaderNavigationSheet.searchNoticeFor(
                    'needs_ocr',
                  ),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('reader-search-field'));

    await tester.enterText(field, 'm');
    await tester.enterText(field, 'mar');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(queries, ['mar'], reason: 'typing is debounced');
    expect(find.text('sumário'), findsNothing);
    expect(find.text('p. 40 · Capítulo'), findsOneWidget);

    await tester.enterText(field, 'nada');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.textContaining('Rode o OCR'), findsOneWidget);

    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pump();
    expect(find.text('sumário'), findsOneWidget);

    await tester.enterText(field, 'mar');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.tap(find.text('trecho da página 12'));
    await tester.pumpAndSettle();
    expect(selected, 12);
    expect(find.byType(ReaderNavigationSheet), findsNothing);
  });

  test('only extracted books search without a notice', () {
    expect(ReaderNavigationSheet.searchNoticeFor('local_done'), isNull);
    expect(ReaderNavigationSheet.searchNoticeFor('ai_done'), isNull);
    expect(ReaderNavigationSheet.searchNoticeFor('pending'), isNotNull);
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/features/reader/domain/offline_dictionary.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/word_lookup_sheet.dart';

void main() {
  group('OfflineDictionary linguistic & domain coverage (#8)', () {
    test('resolves Portuguese verb inflections such as "dirige" -> "dirigir"',
        () {
      final hit = OfflineDictionary.lookup('dirige');
      expect(hit.isFound, isTrue);
      expect(hit.headword, 'dirigir');
      expect(hit.domain, DictionaryDomain.portugues);
      expect(hit.etymology, isNotNull);

      expect(OfflineDictionary.lookup('compreendem').headword, 'compreender');
      expect(OfflineDictionary.lookup('heurísticas').headword, 'heurística');
    });

    test('covers Psicologia, Psiquiatria, Psicopatologia, and Filosofia terms',
        () {
      final psi = OfflineDictionary.lookup('recalque');
      expect(psi.isFound, isTrue);
      expect(psi.domain, DictionaryDomain.psicologia);

      final psiq = OfflineDictionary.lookup('acatisia');
      expect(psi.isFound, isTrue);
      expect(psiq.domain, DictionaryDomain.psiquiatria);

      final psicopat = OfflineDictionary.lookup('anedonia');
      expect(psicopat.isFound, isTrue);
      expect(psicopat.domain, DictionaryDomain.psicopatologia);

      final fil = OfflineDictionary.lookup('epistemologia');
      expect(fil.isFound, isTrue);
      expect(fil.domain, DictionaryDomain.filosofia);
    });

    test('covers Inglês, Latim, and Grego (Unicode & transliterated)', () {
      final eng = OfflineDictionary.lookup('double bind');
      expect(eng.isFound, isTrue);
      expect(eng.domain, DictionaryDomain.ingles);

      final lat = OfflineDictionary.lookup('tabula rasa');
      expect(lat.isFound, isTrue);
      expect(lat.domain, DictionaryDomain.latim);

      final greekUnicode = OfflineDictionary.lookup('λόγος');
      expect(greekUnicode.isFound, isTrue);
      expect(greekUnicode.headword, 'logos');
      expect(greekUnicode.domain, DictionaryDomain.grego);

      final greekPolytonic = OfflineDictionary.lookup('ἀλήθεια');
      expect(greekPolytonic.isFound, isTrue);
      expect(greekPolytonic.headword, 'aletheia');

      final greekAscii = OfflineDictionary.lookup('phronesis');
      expect(greekAscii.isFound, isTrue);
      expect(greekAscii.domain, DictionaryDomain.grego);
    });

    test(
      'ranks multi-domain senses by inferred context and exposes secondarySenses',
      () {
        final inferredPsych = OfflineDictionary.inferDomainsFromContext(
          bookTitle: 'Manual de Psiquiatria Clínica',
          bookTags: const ['psicopatologia'],
          excerpt: 'O paciente apresenta insight preservado.',
        );
        expect(inferredPsych, contains(DictionaryDomain.psiquiatria));

        final clinicalInsight = OfflineDictionary.lookup(
          'insight',
          preferredDomains: {DictionaryDomain.psiquiatria},
        );
        expect(clinicalInsight.isFound, isTrue);
        expect(clinicalInsight.domain, DictionaryDomain.psiquiatria);
        expect(clinicalInsight.secondarySenses, isNotEmpty);

        final englishInsight = OfflineDictionary.lookup(
          'insight',
          filterDomain: DictionaryDomain.ingles,
        );
        expect(englishInsight.isFound, isTrue);
        expect(englishInsight.domain, DictionaryDomain.ingles);
      },
    );

    test('provides fuzzy suggestions for near-miss queries', () {
      final typo = OfflineDictionary.lookup('anednia');
      expect(typo.isFound, isFalse);
      expect(typo.suggestions, contains('anedonia'));
    });

    testWidgets(
      'WordLookupSheet shows domain chips, filters senses, and applies clickable suggestion chips',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: WordLookupSheet(
                  bookId: 'book-1',
                  bookTitle: 'Introdução à Psicologia e Filosofia',
                  currentPage: 7,
                  selectedTerm: 'dirige',
                  contextExcerpt: 'A quem este livro se dirige.',
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('dirigir'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('dict-domain-psicologia')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('dict-domain-grego')),
          findsOneWidget,
        );

        // Search a multi-domain term ("insight"), then narrow via English chip.
        await tester.enterText(find.byType(TextField), 'insight');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump();
        expect(find.text('insight'), findsWidgets);

        final englishChip = find.byKey(const ValueKey('dict-domain-ingles'));
        await tester.ensureVisible(englishChip);
        await tester.pump();
        await tester.tap(englishChip);
        await tester.pump();
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('dict-primary-domain'))).data,
          'Inglês',
        );

        // Switch back to Todos and test clickable typo suggestion chip.
        final allChip = find.byKey(const ValueKey('dict-domain-all'));
        await tester.ensureVisible(allChip);
        await tester.pump();
        await tester.tap(allChip);
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'anednia');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump();
        expect(
          find.byKey(const ValueKey('dict-suggestion-anedonia')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('dict-suggestion-anedonia')),
        );
        await tester.pump();
        expect(find.text('anedonia'), findsWidgets);
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('dict-primary-domain'))).data,
          'Psicopatologia',
        );
      },
    );
  });
}

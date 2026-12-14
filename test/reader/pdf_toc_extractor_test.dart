import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/features/reader/domain/chapter_progress_calculator.dart';
import 'package:projeto_leitor/features/reader/domain/pdf_toc_extractor.dart';
import 'package:projeto_leitor/features/reader/domain/toc_cache_store.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/toc_bottom_sheet.dart';

void main() {
  group('PdfTocExtractor cascade (#7)', () {
    test('Tier 1 prioritizes valid embedded outline when available', () {
      const embedded = [
        ChapterOutlineEntry(title: 'Prefácio', startPage: 3, depth: 0),
        ChapterOutlineEntry(title: 'Capítulo 1', startPage: 12, depth: 0),
      ];
      final res = PdfTocExtractor.extract(
        totalPages: 100,
        embeddedOutline: embedded,
        lines: const [],
      );
      expect(res.source, TocSource.embedded);
      expect(res.entries, hasLength(2));
      expect(res.entries.first.title, 'Prefácio');
    });

    test(
      'Tier 2 extracts printed SUMÁRIO with dotted leaders and calibrates page offset',
      () {
        // Front matter shifts printed numbering: printed page 7 sits on PDF page 6 -> offset = -1.
        const lines = [
          TocPageLine(
            pageNumber: 4,
            text: 'SUMÁRIO',
            fontSize: 22,
            topNorm: 0.20,
            bottomNorm: 0.25,
            leftNorm: 0.35,
          ),
          TocPageLine(
            pageNumber: 4,
            text: 'INTRODUÇÃO .............................. 6',
            fontSize: 12,
            topNorm: 0.34,
            bottomNorm: 0.37,
            leftNorm: 0.14,
          ),
          TocPageLine(
            pageNumber: 4,
            text: 'O MAGO .................................. 24',
            fontSize: 12,
            topNorm: 0.40,
            bottomNorm: 0.43,
            leftNorm: 0.14,
          ),
          TocPageLine(
            pageNumber: 4,
            text: 'A PAPISA ................................ 92',
            fontSize: 12,
            topNorm: 0.46,
            bottomNorm: 0.49,
            leftNorm: 0.14,
          ),
          TocPageLine(
            pageNumber: 4,
            text: 'POSFÁCIO ................................ 285',
            fontSize: 12,
            topNorm: 0.52,
            bottomNorm: 0.55,
            leftNorm: 0.14,
          ),
          // Header printed page numbers on actual content pages (pdfPage = printed - 1).
          TocPageLine(
            pageNumber: 6,
            text: '— 7 —',
            fontSize: 10,
            topNorm: 0.06,
            bottomNorm: 0.08,
            leftNorm: 0.48,
          ),
          TocPageLine(
            pageNumber: 7,
            text: '— 8 —',
            fontSize: 10,
            topNorm: 0.06,
            bottomNorm: 0.08,
            leftNorm: 0.48,
          ),
        ];

        final res = PdfTocExtractor.extract(
          totalPages: 283,
          embeddedOutline: const [],
          lines: lines,
        );

        expect(res.source, TocSource.printedToc);
        expect(res.entries, hasLength(4));
        expect(res.entries[0].title, 'INTRODUÇÃO');
        expect(res.entries[0].startPage, 5); // 6 + (-1)
        expect(res.entries[1].title, 'O MAGO');
        expect(res.entries[1].startPage, 23); // 24 + (-1)
        expect(res.entries[2].startPage, 91); // 92 + (-1)
        expect(res.entries[3].startPage, 283); // clamped cleanly
      },
    );

    test(
      'Tier 3 extracts chapters from typographic text hierarchy & strips running headers',
      () {
        final lines = <TocPageLine>[];
        // Recurring header repeated across 4 pages should be ignored.
        for (var p = 1; p <= 4; p++) {
          lines.add(
            TocPageLine(
              pageNumber: p,
              text: 'A IMAGEM DA ALMA',
              fontSize: 18,
              topNorm: 0.05,
              bottomNorm: 0.08,
              leftNorm: 0.25,
            ),
          );
          lines.add(
            TocPageLine(
              pageNumber: p,
              text:
                  'Este parágrafo longo representa o corpo contínuo de texto normal com mais de quarenta caracteres.',
              fontSize: 11,
              topNorm: 0.40,
              bottomNorm: 0.43,
              leftNorm: 0.12,
            ),
          );
        }

        lines.addAll(const [
          TocPageLine(
            pageNumber: 1,
            text: 'CAPÍTULO 1: FUNDAMENTOS',
            fontSize: 19,
            topNorm: 0.20,
            bottomNorm: 0.24,
            leftNorm: 0.12,
          ),
          TocPageLine(
            pageNumber: 2,
            text: '1.1 A Estrutura Psíquica',
            fontSize: 15,
            topNorm: 0.22,
            bottomNorm: 0.25,
            leftNorm: 0.12,
          ),
          TocPageLine(
            pageNumber: 4,
            text: 'Conclusão Clínica',
            fontSize: 18,
            topNorm: 0.19,
            bottomNorm: 0.23,
            leftNorm: 0.12,
          ),
        ]);

        final res = PdfTocExtractor.extract(
          totalPages: 40,
          embeddedOutline: const [],
          lines: lines,
        );

        expect(res.source, TocSource.textHierarchy);
        expect(
          res.entries.map((e) => e.title).toList(),
          [
            'CAPÍTULO 1: FUNDAMENTOS',
            '1.1 A Estrutura Psíquica',
            'Conclusão Clínica',
          ],
        );
        expect(res.entries[0].depth, 0);
        expect(res.entries[0].startPage, 1);
        expect(res.entries[1].depth, 1);
        expect(res.entries[1].startPage, 2);
      },
    );
  });

  group('FileTocCacheStore & TocBottomSheet', () {
    test('round-trips and invalidates cached TOC JSON atomically', () async {
      final tempDir = await Directory.systemTemp.createTemp('toc_cache_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final store = FileTocCacheStore(directoryProvider: () async => tempDir);
      const sample = ExtractedTocResult(
        source: TocSource.printedToc,
        entries: [
          ChapterOutlineEntry(title: 'Introdução', startPage: 6, depth: 0),
          ChapterOutlineEntry(title: 'Seção 1.1', startPage: 10, depth: 1),
        ],
      );

      await store.save('hash_abc_123', sample);
      final loaded = await store.load('hash_abc_123');
      expect(loaded, isNotNull);
      expect(loaded!.source, TocSource.printedToc);
      expect(loaded.entries, hasLength(2));
      expect(loaded.entries[1].title, 'Seção 1.1');
      expect(loaded.entries[1].depth, 1);

      await store.invalidate('hash_abc_123');
      expect(await store.load('hash_abc_123'), isNull);
    });

    testWidgets(
      'TocBottomSheet displays source label, entries, triggers onSelectPage and onReanalyze',
      (tester) async {
        int? selectedPage;
        var reanalyzeCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TocBottomSheet(
                source: TocSource.textHierarchy,
                entries: const [
                  ChapterOutlineEntry(
                    title: 'O Mago',
                    startPage: 24,
                    depth: 0,
                  ),
                  ChapterOutlineEntry(
                    title: 'Mitos Gregos',
                    startPage: 196,
                    depth: 1,
                  ),
                ],
                onReanalyze: () => reanalyzeCalls++,
                onSelectPage: (page) => selectedPage = page,
              ),
            ),
          ),
        );

        expect(
          find.text('Capítulos detectados pela hierarquia do texto'),
          findsOneWidget,
        );
        expect(find.text('O Mago'), findsOneWidget);
        expect(find.text('p. 24'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('btn-reanalyze-toc')));
        await tester.pump();
        expect(reanalyzeCalls, 1);

        await tester.tap(find.text('Mitos Gregos'));
        await tester.pump();
        expect(selectedPage, 196);
      },
    );
  });
}

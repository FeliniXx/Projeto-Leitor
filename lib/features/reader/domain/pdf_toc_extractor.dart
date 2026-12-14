import 'dart:math' as math;

import 'chapter_progress_calculator.dart';

/// Origin of a resolved table of contents.
enum TocSource {
  embedded,
  printedToc,
  textHierarchy,
  none;

  String get storageValue {
    return switch (this) {
      TocSource.embedded => 'embedded',
      TocSource.printedToc => 'printed_toc',
      TocSource.textHierarchy => 'text_hierarchy',
      TocSource.none => 'none',
    };
  }

  static TocSource fromStorage(String? raw) {
    return switch (raw) {
      'embedded' => TocSource.embedded,
      'printed_toc' => TocSource.printedToc,
      'text_hierarchy' => TocSource.textHierarchy,
      _ => TocSource.none,
    };
  }

  String get label {
    return switch (this) {
      TocSource.embedded => 'Sumário embutido do PDF',
      TocSource.printedToc => 'Sumário detectado nas páginas iniciais',
      TocSource.textHierarchy => 'Capítulos detectados pela hierarquia do texto',
      TocSource.none => 'Nenhum capítulo identificado',
    };
  }
}

/// Complete table-of-contents extraction output.
class ExtractedTocResult {
  const ExtractedTocResult({
    this.entries = const [],
    this.source = TocSource.none,
  });

  final List<ChapterOutlineEntry> entries;
  final TocSource source;
}

/// Engine-agnostic visual line on a PDF page used for TOC & heading analysis.
class TocPageLine {
  const TocPageLine({
    required this.pageNumber,
    required this.text,
    required this.fontSize,
    required this.topNorm,
    required this.bottomNorm,
    required this.leftNorm,
  });

  final int pageNumber;
  final String text;
  final double fontSize;
  final double topNorm;
  final double bottomNorm;
  final double leftNorm;
}

/// Cascade extractor generating a hierarchical table of contents from:
/// 1) embedded PDF outline,
/// 2) printed TOC pages (`SUMÁRIO` / dotted leaders + page-offset calibration),
/// 3) typographic heading hierarchy & structural chapter markers.
class PdfTocExtractor {
  const PdfTocExtractor._();

  static final RegExp _tocHeadingRegex = RegExp(
    r'^(?:sum[aá]rio|[ií]ndice(?:\s+geral)?|conte[uú]do|table\s+of\s+contents|contents)\s*:?$',
    caseSensitive: false,
  );

  static final RegExp _dottedLeaderLineRegex = RegExp(
    r'^(.{2,100}?)\s*[.\u2026·•_-]{2,}\s*(\d{1,4})\s*$',
  );

  static final RegExp _spacedPageLineRegex = RegExp(
    r'^(.{2,100}?)(?:\t+|\s{2,})(\d{1,4})\s*$',
  );

  static final RegExp _prefixedTocLineRegex = RegExp(
    r'^((?:cap[ií]tulo|parte|se[cç][aã]o|li[cç][aã]o|introdu[cç][aã]o|pref[aá]cio|pr[oó]logo|posf[aá]cio|ep[ií]logo|ap[eê]ndice|[ivxlcdm]{1,6}|\d+(?:\.\d+)*)\b.{1,90}?)\s+(\d{1,4})\s*$',
    caseSensitive: false,
  );

  static final RegExp _structuralHeadingRegex = RegExp(
    r'^(?:cap[ií]tulo|parte|livro|se[cç][aã]o|li[cç][aã]o|introdu[cç][aã]o|pref[aá]cio|pr[oó]logo|ep[ií]logo|posf[aá]cio|conclus[aã]o|ap[eê]ndice)\b.*$|^(?:\d+(?:\.\d+){0,2}|[IVXLCDM]{1,6})\s*[.\-–:]\s+[A-ZÁÉÍÓÚÂÊÔÃÕÇ].{2,80}$',
    caseSensitive: false,
  );

  static ExtractedTocResult extract({
    required int totalPages,
    List<ChapterOutlineEntry> embeddedOutline = const [],
    required List<TocPageLine> lines,
  }) {
    if (totalPages <= 0) {
      return const ExtractedTocResult();
    }

    final validEmbedded = embeddedOutline
        .where(
          (e) =>
              e.title.trim().isNotEmpty &&
              e.startPage >= 1 &&
              e.startPage <= totalPages,
        )
        .toList(growable: false);
    if (validEmbedded.isNotEmpty) {
      return ExtractedTocResult(
        entries: List<ChapterOutlineEntry>.unmodifiable(validEmbedded),
        source: TocSource.embedded,
      );
    }

    final printed = parsePrintedToc(
      totalPages: totalPages,
      lines: lines,
    );
    if (printed.entries.length >= 2) {
      return printed;
    }

    final hierarchy = extractFromTextHierarchy(
      totalPages: totalPages,
      lines: lines,
    );
    if (hierarchy.entries.isNotEmpty) {
      return hierarchy;
    }

    if (printed.entries.isNotEmpty) {
      return printed;
    }

    return const ExtractedTocResult();
  }

  /// Parses printed TOC pages (e.g. `SUMÁRIO`, `INTRODUÇÃO ..... 6`) and
  /// calibrates printed-page-number vs PDF-index offset (`pdfPage - printed`).
  static ExtractedTocResult parsePrintedToc({
    required int totalPages,
    required List<TocPageLine> lines,
  }) {
    if (lines.isEmpty || totalPages <= 0) {
      return const ExtractedTocResult();
    }

    final linesByPage = <int, List<TocPageLine>>{};
    for (final line in lines) {
      linesByPage.putIfAbsent(line.pageNumber, () => []).add(line);
    }

    final maxFrontScanPage = math.min(20, totalPages);
    int? tocStartPage;
    for (var p = 1; p <= maxFrontScanPage; p++) {
      final pageLines = linesByPage[p];
      if (pageLines == null) continue;
      final hasTocHeader = pageLines.any(
        (l) => _tocHeadingRegex.hasMatch(l.text.trim()),
      );
      if (hasTocHeader) {
        tocStartPage = p;
        break;
      }
    }

    if (tocStartPage == null) {
      return const ExtractedTocResult();
    }

    final rawEntries = <({String title, int printedPage, double leftNorm})>[];
    final maxTocEndPage = math.min(tocStartPage + 3, maxFrontScanPage);
    var actualTocEndPage = tocStartPage;
    for (var p = tocStartPage; p <= maxTocEndPage; p++) {
      final pageLines = linesByPage[p];
      if (pageLines == null) break;

      var matchesOnThisPage = 0;
      for (final line in pageLines) {
        final text = line.text.trim();
        if (text.isEmpty || _tocHeadingRegex.hasMatch(text)) continue;

        final parsed = _parsePrintedTocLine(text);
        if (parsed != null &&
            parsed.printedPage >= 1 &&
            parsed.printedPage <= totalPages + 40) {
          rawEntries.add((
            title: parsed.title,
            printedPage: parsed.printedPage,
            leftNorm: line.leftNorm,
          ));
          matchesOnThisPage++;
        }
      }
      if (matchesOnThisPage > 0) {
        actualTocEndPage = p;
      } else if (p > tocStartPage) {
        break;
      }
    }

    if (rawEntries.length < 2) {
      return const ExtractedTocResult();
    }

    final pageOffset = _estimatePageOffset(
      lines: lines,
      rawEntries: rawEntries,
      tocEndPage: actualTocEndPage,
    );

    final baseLeft = rawEntries.map((e) => e.leftNorm).reduce(math.min);
    final entries = <ChapterOutlineEntry>[];
    for (final raw in rawEntries) {
      final mappedPage = (raw.printedPage + pageOffset).clamp(1, totalPages);
      final depth = _inferDepth(raw.title, raw.leftNorm, baseLeft);
      entries.add(
        ChapterOutlineEntry(
          title: raw.title,
          startPage: mappedPage,
          depth: depth,
        ),
      );
    }

    return ExtractedTocResult(
      entries: List<ChapterOutlineEntry>.unmodifiable(entries),
      source: TocSource.printedToc,
    );
  }

  /// Extracts chapters and sections using visual typographic hierarchy and
  /// structural heading markers while stripping recurring headers/footers.
  static ExtractedTocResult extractFromTextHierarchy({
    required int totalPages,
    required List<TocPageLine> lines,
  }) {
    if (lines.isEmpty || totalPages <= 0) {
      return const ExtractedTocResult();
    }

    final headerFooterPages = <String, Set<int>>{};
    final allFontSizes = <double>[];
    final bodyFontSizes = <double>[];

    for (final line in lines) {
      final trimmed = line.text.trim();
      if (trimmed.isEmpty) continue;
      if (line.fontSize > 0) {
        allFontSizes.add(line.fontSize);
        if (trimmed.length >= 25 &&
            line.topNorm >= 0.12 &&
            line.bottomNorm <= 0.88) {
          bodyFontSizes.add(line.fontSize);
        }
      }

      if (line.topNorm < 0.12 || line.bottomNorm > 0.88) {
        final key = trimmed.toLowerCase();
        headerFooterPages.putIfAbsent(key, () => <int>{}).add(line.pageNumber);
      }
    }

    final sourceSizes = bodyFontSizes.isNotEmpty ? bodyFontSizes : allFontSizes;
    if (sourceSizes.isEmpty) {
      return const ExtractedTocResult();
    }
    final medianBodyFont = _median(sourceSizes);
    if (medianBodyFont <= 0) {
      return const ExtractedTocResult();
    }

    final recurringMarginLines = <String>{
      for (final e in headerFooterPages.entries)
        if (e.value.length >= 3) e.key,
    };

    final candidates = <TocPageLine>[];
    for (final line in lines) {
      final trimmed = line.text.trim();
      if (trimmed.length < 3 || trimmed.length > 95) continue;
      if (_tocHeadingRegex.hasMatch(trimmed)) continue;
      if (recurringMarginLines.contains(trimmed.toLowerCase())) continue;
      if (RegExp(r'^[-–—\s]*\d{1,4}[-–—\s]*$').hasMatch(trimmed)) continue;
      if (trimmed.endsWith(',') || trimmed.endsWith(';')) continue;
      if (!RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(trimmed)) continue;

      final isLargeHeading = line.fontSize >= medianBodyFont * 1.28;
      final isStructural = _structuralHeadingRegex.hasMatch(trimmed) &&
          line.fontSize >= medianBodyFont * 1.02;

      if (isLargeHeading || isStructural) {
        candidates.add(line);
      }
    }

    if (candidates.isEmpty) {
      return const ExtractedTocResult();
    }

    // Merge consecutive wrapped heading lines on the same page.
    final merged = <TocPageLine>[];
    for (final curr in candidates) {
      if (merged.isEmpty) {
        merged.add(curr);
        continue;
      }
      final prev = merged.last;
      final samePage = prev.pageNumber == curr.pageNumber;
      final sizeRatio = prev.fontSize > 0 ? curr.fontSize / prev.fontSize : 1.0;
      final verticalGap = curr.topNorm - prev.bottomNorm;

      if (samePage &&
          sizeRatio >= 0.88 &&
          sizeRatio <= 1.14 &&
          verticalGap >= -0.02 &&
          verticalGap <= 0.055 &&
          (prev.text.length + curr.text.length) <= 115) {
        merged[merged.length - 1] = TocPageLine(
          pageNumber: prev.pageNumber,
          text: '${prev.text.trim()} ${curr.text.trim()}',
          fontSize: math.max(prev.fontSize, curr.fontSize),
          topNorm: prev.topNorm,
          bottomNorm: curr.bottomNorm,
          leftNorm: math.min(prev.leftNorm, curr.leftNorm),
        );
      } else {
        merged.add(curr);
      }
    }

    final entries = <ChapterOutlineEntry>[];
    String? lastKey;
    for (final h in merged) {
      final cleanTitle = h.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      final dedupKey = '${h.pageNumber}:${cleanTitle.toLowerCase()}';
      if (dedupKey == lastKey) continue;
      lastKey = dedupKey;

      final isMajor = h.fontSize >= medianBodyFont * 1.55 ||
          RegExp(r'^(?:PARTE|LIVRO|CAP[ÍI]TULO|INTRODU[ÇC][ÃA]O|POSF[ÁA]CIO)\b',
                  caseSensitive: false)
              .hasMatch(cleanTitle);
      final depth = isMajor ? 0 : (h.fontSize >= medianBodyFont * 1.28 ? 1 : 1);

      entries.add(
        ChapterOutlineEntry(
          title: cleanTitle,
          startPage: h.pageNumber.clamp(1, totalPages),
          depth: depth,
        ),
      );
    }

    return ExtractedTocResult(
      entries: List<ChapterOutlineEntry>.unmodifiable(entries),
      source: TocSource.textHierarchy,
    );
  }

  static ({String title, int printedPage})? _parsePrintedTocLine(String text) {
    for (final rx in [_dottedLeaderLineRegex, _spacedPageLineRegex, _prefixedTocLineRegex]) {
      final m = rx.firstMatch(text);
      if (m == null) continue;
      final title = m.group(1)!.replaceAll(RegExp(r'[\s.\u2026·•_-]+$'), '').trim();
      final page = int.tryParse(m.group(2)!);
      if (title.length >= 2 &&
          page != null &&
          RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(title)) {
        return (title: title, printedPage: page);
      }
    }
    return null;
  }

  static int _estimatePageOffset({
    required List<TocPageLine> lines,
    required List<({String title, int printedPage, double leftNorm})> rawEntries,
    required int tocEndPage,
  }) {
    // 1. Calibrate from standalone running page numbers in header/footer bands.
    final offsets = <int>[];
    for (final line in lines) {
      if (line.pageNumber <= tocEndPage) continue;
      if (line.topNorm > 0.14 && line.bottomNorm < 0.86) continue;
      final m = RegExp(r'^[-–—\s]*(\d{1,4})[-–—\s]*$').firstMatch(line.text.trim());
      if (m == null) continue;
      final printedNum = int.tryParse(m.group(1)!);
      if (printedNum == null || printedNum < 1) continue;
      final diff = line.pageNumber - printedNum;
      if (diff.abs() <= 40) {
        offsets.add(diff);
      }
    }
    if (offsets.isNotEmpty) {
      offsets.sort();
      return offsets[offsets.length ~/ 2];
    }

    // 2. Fallback: find exact heading match of an early TOC entry in body pages.
    for (final entry in rawEntries.take(5)) {
      final normTitle = entry.title.toLowerCase();
      for (final line in lines) {
        if (line.pageNumber <= tocEndPage) continue;
        final candidate = line.text.trim().toLowerCase();
        if (candidate == normTitle ||
            (normTitle.length >= 5 && candidate.contains(normTitle))) {
          final diff = line.pageNumber - entry.printedPage;
          if (diff.abs() <= 40) {
            return diff;
          }
        }
      }
    }

    return 0;
  }

  static int _inferDepth(String title, double leftNorm, double baseLeft) {
    if (RegExp(r'^\d+\.\d+\.\d+').hasMatch(title)) return 2;
    if (RegExp(r'^\d+\.\d+').hasMatch(title)) return 1;
    if (leftNorm - baseLeft > 0.08) return 2;
    if (leftNorm - baseLeft > 0.03) return 1;
    return 0;
  }

  static double _median(List<double> values) {
    final sorted = List<double>.of(values)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) * 0.5;
  }
}

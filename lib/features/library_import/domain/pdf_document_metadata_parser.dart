import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Resolved book title and normalized author extracted from PDF binary metadata,
/// front-matter pages, and cleaned filename heuristics.
class ParsedPdfIdentity {
  const ParsedPdfIdentity({
    required this.title,
    this.author,
  });

  final String title;
  final String? author;
}

/// Pure-Dart extractor for real PDF author & title metadata without depending on
/// PDFium bindings.
class PdfDocumentMetadataParser {
  const PdfDocumentMetadataParser._();

  static const Set<String> _junkAuthorKeywords = {
    'microsoft word',
    'adobe',
    'indesign',
    'unknown',
    'admin',
    'administrator',
    'user',
    'usuario',
    'usuário',
    'untitled',
    'calibre',
    'pdfium',
    'document',
    'acrobat',
    'writer',
    'nitro',
    'foxit',
    'libreoffice',
    'google docs',
    'latex',
    'scanner',
    'hp',
    'canon',
    'epson',
    'samsung',
  };

  static const Set<String> _junkTitleKeywords = {
    'microsoft word',
    'untitled',
    'sem título',
    'sem titulo',
    'document',
    'documento',
    'adobe indesign',
    'calibre',
    'presentation',
  };

  static const Set<String> _nonAuthorCoverWords = {
    'editora',
    'edicao',
    'edição',
    'sumario',
    'sumário',
    'indice',
    'índice',
    'prefacio',
    'prefácio',
    'capitulo',
    'capítulo',
    'introducao',
    'introdução',
    'todos',
    'direitos',
    'reservados',
    'isbn',
    'issn',
    'cdd',
    'cdu',
    'impresso',
    'brasil',
    'brazil',
    'copyright',
    'capa',
    'diagramacao',
    'diagramação',
    'traducao',
    'tradução',
    'revisao',
    'revisão',
    'volume',
    'tomo',
    'livro',
    'parte',
    'psicologia',
    'psiquiatria',
    'filosofia',
    'universidade',
    'faculdade',
    'instituto',
    'catalogacao',
    'catalogação',
    'biblioteca',
  };

  static const Set<String> _lowercaseNameParticles = {
    'de',
    'da',
    'do',
    'dos',
    'das',
    'e',
    'del',
    'della',
    'di',
    'von',
    'van',
    'der',
    'du',
    'la',
    'le',
  };

  /// Parses XMP (`<dc:creator>`, `<dc:title>`) in UTF-8 and PDF `/Info`
  /// dictionary entries (`/Author`, `/Title`) from raw header/trailer PDF bytes.
  static ({String? title, String? author}) parseBinaryHeaderAndTrailer(
    Uint8List bytes,
  ) {
    if (bytes.isEmpty) return (title: null, author: null);
    final rawLatin = latin1.decode(bytes, allowInvalid: true);
    final rawUtf8 = utf8.decode(bytes, allowMalformed: true);

    String? title = _extractXmpTagValue(rawUtf8, 'dc:title') ??
        _extractPdfInfoString(rawLatin, 'Title');
    String? author = _extractXmpTagValue(rawUtf8, 'dc:creator') ??
        _extractPdfInfoString(rawLatin, 'Author');

    title = _sanitizeCandidateTitle(title);
    author = normalizeAuthorName(author);

    return (title: title, author: author);
  }

  /// Extracts author and candidate title from front-matter page text (pages 1..6),
  /// recognizing Brazilian CIP catalog cards (`SOBRENOME, Nome`), explicit
  /// attribution prefixes (`Autor:`, `Por `, `By `), copyright lines, and
  /// title-page standalone author lines.
  static ({String? title, String? author}) parseFrontMatterText(
    List<String> frontPagesText,
  ) {
    String? foundAuthor;
    String? foundTitle;
    final matchedAuthorRawLines = <String>{};
    final pageLinesList = <List<String>>[];

    for (final pageText in frontPagesText) {
      if (pageText.trim().isEmpty) {
        pageLinesList.add(const []);
        continue;
      }
      pageLinesList.add(
        pageText
            .split(RegExp(r'\r?\n'))
            .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
            .where((l) => l.isNotEmpty)
            .toList(growable: false),
      );
    }

    // Pass 1 across all front pages: high-confidence CIP cards, explicit
    // attribution markers ("Autor:", "Por ", "By "), and copyright lines.
    for (final lines in pageLinesList) {
      for (final line in lines) {
        final cipMatch = RegExp(
          r'^([A-ZÁÉÍÓÚÂÊÔÃÕÇ]{2,}(?:\s+[A-ZÁÉÍÓÚÂÊÔÃÕÇ]{2,})*),\s*([A-ZÁÉÍÓÚÂÊÔÃÕÇ][A-Za-zÀ-ÿ\s.\-]{2,45}?)(?:,\s*\d{4}\s*[-–]?(?:\d{4})?)?\.?$',
        ).firstMatch(line);
        if (cipMatch != null) {
          final rawCip = '${cipMatch.group(1)}, ${cipMatch.group(2)}';
          final candidate = normalizeAuthorName(rawCip);
          if (candidate != null && _looksLikeHumanName(candidate)) {
            foundAuthor ??= candidate;
            matchedAuthorRawLines.add(line);
          }
        }

        final explicitMatch = RegExp(
          r'^(?:Autor(?:a)?|Organizador(?:a)?|Escrito\s+por|Por|By)\s*[:\-]?\s+(.{3,70})$',
          caseSensitive: false,
        ).firstMatch(line);
        if (explicitMatch != null) {
          final candidate = normalizeAuthorName(explicitMatch.group(1));
          if (candidate != null && _looksLikeHumanName(candidate)) {
            foundAuthor ??= candidate;
            matchedAuthorRawLines.add(line);
          }
        }

        final copyrightMatch = RegExp(
          r'^(?:Copyright\s*)?[©(c)]\s*(?:19|20)\d{2}\s+(?:por\s+|by\s+)?(.{3,65})$',
          caseSensitive: false,
        ).firstMatch(line);
        if (copyrightMatch != null) {
          final candidate = normalizeAuthorName(
            copyrightMatch.group(1)?.replaceAll(
                  RegExp(
                    r'\b(?:todos os direitos|all rights).*',
                    caseSensitive: false,
                  ),
                  '',
                ),
          );
          if (candidate != null && _looksLikeHumanName(candidate)) {
            foundAuthor ??= candidate;
            matchedAuthorRawLines.add(line);
          }
        }
      }
    }

    // Pass 2: cover / title-page standalone author line fallback on pages 1..3.
    if (foundAuthor == null) {
      for (var pageIdx = 0;
          pageIdx < pageLinesList.length && pageIdx < 3;
          pageIdx++) {
        final lines = pageLinesList[pageIdx];
        if (lines.length > 28) continue;
        for (final line in lines) {
          if (_isLikelyAuthorCoverLine(line)) {
            final normalized = normalizeAuthorName(line);
            if (normalized != null && _looksLikeHumanName(normalized)) {
              foundAuthor = normalized;
              matchedAuthorRawLines.add(line);
              break;
            }
          }
        }
        if (foundAuthor != null) break;
      }
    }

    // Capture plausible title on first 2 pages skipping author & CIP header lines.
    for (var pageIdx = 0;
        pageIdx < pageLinesList.length && pageIdx < 2;
        pageIdx++) {
      for (final line in pageLinesList[pageIdx].take(6)) {
        if (matchedAuthorRawLines.contains(line)) continue;
        if (foundAuthor != null &&
            line.toLowerCase() == foundAuthor.toLowerCase()) {
          continue;
        }
        if (_isPlausibleFrontTitle(line)) {
          foundTitle = line;
          break;
        }
      }
      if (foundTitle != null) break;
    }

    return (title: _sanitizeCandidateTitle(foundTitle), author: foundAuthor);
  }

  /// Cleans dirty download/forwarding filenames (such as
  /// `"Enviando por email Chapeu do mago  Italo Marsili.pdf"`) into a readable
  /// book title and optional author when formatted as `"Title - Author"` or
  /// `"Title  Author"`.
  static ({String title, String? author}) parseFileName(String fileName) {
    var base = p.basenameWithoutExtension(fileName).trim();
    base = base.replaceAll('_', ' ');

    // Remove noisy email/download prefixes repeatedly if stacked.
    final prefixRegex = RegExp(
      r'^(?:enviando\s+por\s+e-?mail|encaminhad[oa]|fwd?|enc|re|c[oó]pia\s+de|copy\s+of|download\s+de)\s*[:\-–—]?\s*',
      caseSensitive: false,
    );
    var changed = true;
    while (changed) {
      final updated = base.replaceFirst(prefixRegex, '').trimLeft();
      changed = updated != base;
      base = updated;
    }

    // Strip trailing tags like "[ebook]", "(z-lib.org)", "(1)".
    base = base
        .replaceAll(RegExp(r'\[[^\]]{1,40}\]'), ' ')
        .replaceAll(
          RegExp(
            r'\((?:[^)]*(?:z-lib|pdf|ebook|libgen|revista|scan|copy|\d{1,2})[^)]*)\)',
            caseSensitive: false,
          ),
          ' ',
        )
        .trim();

    String rawTitle = base;
    String? rawAuthor;

    // 1. Explicit separator patterns ("Title - Author", "Title — Author").
    final dashSplit = RegExp(r'^(.{3,}?)\s+[-–—]\s+(.{3,65})$').firstMatch(base);
    if (dashSplit != null) {
      final left = dashSplit.group(1)!.trim();
      final right = dashSplit.group(2)!.trim();
      final rightAuthor = normalizeAuthorName(right);
      if (rightAuthor != null &&
          _looksLikeHumanName(rightAuthor, allowSingleWord: true)) {
        rawTitle = left;
        rawAuthor = rightAuthor;
      }
    } else {
      // 2. Double-space delimiter ("Chapeu do mago  Italo Marsili").
      final doubleSpaceSplit =
          RegExp(r'^(.{3,}?)\s{2,}(.{3,65})$').firstMatch(base);
      if (doubleSpaceSplit != null) {
        final left = doubleSpaceSplit.group(1)!.trim();
        final right = doubleSpaceSplit.group(2)!.trim();
        final rightAuthor = normalizeAuthorName(right);
        if (rightAuthor != null && _looksLikeHumanName(rightAuthor)) {
          rawTitle = left;
          rawAuthor = rightAuthor;
        }
      }
    }

    final cleanTitle =
        rawTitle.replaceAll(RegExp(r'\s+'), ' ').trim();
    return (
      title: cleanTitle.isEmpty ? 'Livro sem título' : cleanTitle,
      author: rawAuthor,
    );
  }

  /// Normalizes author strings (`"MARSILI, Italo, 1983-"`, `"ITALO MARSILI"`,
  /// removes tool/junk metadata) into a clean display name, or `null` if invalid.
  static String? normalizeAuthorName(String? raw) {
    if (raw == null) return null;
    var text = raw.replaceAll(RegExp(r'[\u0000-\u001F]'), ' ').trim();
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return null;

    // Strip trailing dates or CIP markers like ", 1983-" or "(1920-1990)".
    text = text
        .replaceAll(
          RegExp(r'[,\s]*\(?\d{4}\s*[-–]?\s*(?:\d{4})?\)?\.?$'),
          '',
        )
        .replaceAll(RegExp(r'[.,;:]+$'), '')
        .trim();

    if (text.length < 3 || text.length > 80) return null;

    final lower = text.toLowerCase();
    if (_isJunkString(lower, _junkAuthorKeywords)) return null;
    if (RegExp(r'https?://|www\.|@|\.pdf$|\.docx?$', caseSensitive: false)
        .hasMatch(text)) {
      return null;
    }
    if (RegExp(r'^\d+$').hasMatch(text)) return null;

    // Convert "SOBRENOME, Nome" -> "Nome Sobrenome".
    final commaParts = text.split(',');
    if (commaParts.length == 2) {
      final surname = commaParts[0].trim();
      final given = commaParts[1].trim();
      if (surname.isNotEmpty &&
          given.isNotEmpty &&
          surname.split(' ').length <= 3 &&
          given.split(' ').length <= 4) {
        text = '$given $surname';
      }
    }

    // Reject if multi-line prose (> 6 words) or lacks alphabetic letters.
    final words = text.split(RegExp(r'\s+'));
    if (words.length > 6 || !RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(text)) {
      return null;
    }

    final normalizedWords = <String>[];
    for (var i = 0; i < words.length; i++) {
      final rawWord = words[i];
      final cleanLetters = rawWord.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
      final isWordAllUpper = cleanLetters.length >= 2 &&
          rawWord == rawWord.toUpperCase() &&
          rawWord != rawWord.toLowerCase();
      final isWordAllLower = rawWord == rawWord.toLowerCase();

      if (isWordAllUpper || isWordAllLower) {
        final lower = rawWord.toLowerCase();
        if (i > 0 && _lowercaseNameParticles.contains(lower)) {
          normalizedWords.add(lower);
        } else {
          normalizedWords.add(_capitalizeFirst(lower));
        }
      } else {
        normalizedWords.add(rawWord);
      }
    }

    return normalizedWords.join(' ');
  }

  /// Resolves final title and author prioritizing binary `/Info` + XMP,
  /// front-matter pages, and cleaned filename parsing.
  static ParsedPdfIdentity resolve({
    required String fallbackFileName,
    Uint8List? rawHeaderBytes,
    Uint8List? rawTrailerBytes,
    List<String> frontPagesText = const [],
  }) {
    final headerParsed = rawHeaderBytes != null
        ? parseBinaryHeaderAndTrailer(rawHeaderBytes)
        : (title: null, author: null);
    final trailerParsed = rawTrailerBytes != null
        ? parseBinaryHeaderAndTrailer(rawTrailerBytes)
        : (title: null, author: null);
    final frontParsed = parseFrontMatterText(frontPagesText);
    final fileParsed = parseFileName(fallbackFileName);

    final author = headerParsed.author ??
        trailerParsed.author ??
        frontParsed.author ??
        fileParsed.author;

    final rawFilenameDirty = looksLikeRawFilenameTitle(fallbackFileName);
    final binaryOrFrontTitle =
        headerParsed.title ?? trailerParsed.title ?? frontParsed.title;

    final resolvedTitle = (rawFilenameDirty && binaryOrFrontTitle != null)
        ? binaryOrFrontTitle
        : fileParsed.title.isNotEmpty
            ? fileParsed.title
            : (binaryOrFrontTitle ?? 'Livro sem título');

    return ParsedPdfIdentity(
      title: resolvedTitle,
      author: author,
    );
  }

  /// Returns `true` when [title] looks like an uncleaned email/download
  /// filename that can safely be replaced during metadata reanalysis.
  static bool looksLikeRawFilenameTitle(String title) {
    final t = title.trim();
    if (t.isEmpty) return true;
    if (RegExp(
      r'^(?:enviando\s+por\s+e-?mail|encaminhad[oa]|fwd?|enc|c[oó]pia\s+de|copy\s+of)\b',
      caseSensitive: false,
    ).hasMatch(t)) {
      return true;
    }
    if (t.contains('_') ||
        RegExp(r'\.pdf$', caseSensitive: false).hasMatch(t) ||
        t.contains('  ')) {
      return true;
    }
    return false;
  }

  static String? _extractXmpTagValue(String raw, String tagName) {
    final blockMatch = RegExp(
      '<$tagName[^>]*>([\\s\\S]{1,1200}?)</$tagName>',
      caseSensitive: false,
    ).firstMatch(raw);
    if (blockMatch == null) return null;
    final inner = blockMatch.group(1)!;
    final liMatch = RegExp(
      r'<rdf:li[^>]*>([\s\S]{1,300}?)</rdf:li>',
      caseSensitive: false,
    ).firstMatch(inner);
    final rawVal = liMatch != null ? liMatch.group(1)! : inner;
    final stripped = rawVal.replaceAll(RegExp(r'<[^>]+>'), ' ').trim();
    if (stripped.isEmpty) return null;
    return _decodeXmlEntities(stripped);
  }

  static String? _extractPdfInfoString(String raw, String key) {
    // Handle literal "(...)" and hex "<...>" PDF strings.
    final keyPattern = RegExp('/$key\\s*');
    for (final match in keyPattern.allMatches(raw)) {
      final start = match.end;
      if (start >= raw.length) continue;
      final firstChar = raw[start];
      if (firstChar == '(') {
        final decoded = _readPdfLiteralString(raw, start + 1);
        if (decoded != null && decoded.trim().isNotEmpty) {
          return decoded;
        }
      } else if (firstChar == '<' &&
          start + 1 < raw.length &&
          raw[start + 1] != '<') {
        final endHex = raw.indexOf('>', start + 1);
        if (endHex > start + 1 && endHex - start < 1024) {
          final decoded = _decodePdfHexString(raw.substring(start + 1, endHex));
          if (decoded != null && decoded.trim().isNotEmpty) {
            return decoded;
          }
        }
      }
    }
    return null;
  }

  static String? _readPdfLiteralString(String raw, int startIndex) {
    final buf = StringBuffer();
    var depth = 1;
    var i = startIndex;
    final limit = (startIndex + 512).clamp(0, raw.length);

    while (i < limit && depth > 0) {
      final ch = raw[i];
      if (ch == r'\' && i + 1 < limit) {
        final next = raw[i + 1];
        switch (next) {
          case 'n':
            buf.write('\n');
            i += 2;
          case 'r':
            buf.write('\r');
            i += 2;
          case 't':
            buf.write('\t');
            i += 2;
          case 'b':
          case 'f':
            i += 2;
          case '(':
          case ')':
          case r'\':
            buf.write(next);
            i += 2;
          default:
            // Octal escape \ddd
            final octMatch =
                RegExp(r'^[0-7]{1,3}').firstMatch(raw.substring(i + 1));
            if (octMatch != null) {
              final code = int.tryParse(octMatch.group(0)!, radix: 8);
              if (code != null) buf.writeCharCode(code);
              i += 1 + octMatch.group(0)!.length;
            } else {
              buf.write(next);
              i += 2;
            }
        }
        continue;
      }

      if (ch == '(') {
        depth++;
        buf.write(ch);
      } else if (ch == ')') {
        depth--;
        if (depth > 0) buf.write(ch);
      } else {
        buf.write(ch);
      }
      i++;
    }

    if (depth != 0) return null;
    final result = buf.toString().trim();
    if (result.startsWith('\u00FE\u00FF')) {
      return _decodeUtf16BeCodeUnits(
        result.codeUnits.sublist(2),
      );
    }
    return result;
  }

  static String? _decodePdfHexString(String hexRaw) {
    final hex = hexRaw.replaceAll(RegExp(r'\s+'), '');
    if (hex.length < 4 || hex.length.isOdd) return null;
    final bytes = <int>[];
    for (var i = 0; i < hex.length; i += 2) {
      final val = int.tryParse(hex.substring(i, i + 2), radix: 16);
      if (val == null) return null;
      bytes.add(val);
    }
    if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
      return _decodeUtf16BeCodeUnits(bytes.sublist(2));
    }
    return utf8.decode(bytes, allowMalformed: true).trim();
  }

  static String _decodeUtf16BeCodeUnits(List<int> bytes) {
    final codeUnits = <int>[];
    for (var i = 0; i + 1 < bytes.length; i += 2) {
      final unit = (bytes[i] << 8) | bytes[i + 1];
      if (unit != 0) codeUnits.add(unit);
    }
    return String.fromCharCodes(codeUnits).trim();
  }

  static String _decodeXmlEntities(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String? _sanitizeCandidateTitle(String? raw) {
    if (raw == null) return null;
    final clean = raw
        .replaceAll(RegExp(r'[\u0000-\u001F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (clean.length < 2 || clean.length > 160) return null;
    final lower = clean.toLowerCase();
    if (_isJunkString(lower, _junkTitleKeywords)) return null;
    if (RegExp(r'\.(?:pdf|docx?|pptx?)$', caseSensitive: false).hasMatch(clean) ||
        clean.contains(r':\') ||
        clean.startsWith('/Users/') ||
        clean.startsWith('/home/')) {
      return null;
    }
    return clean;
  }

  static bool _isJunkString(String lower, Set<String> junkKeywords) {
    for (final kw in junkKeywords) {
      if (lower == kw || lower.contains(kw)) return true;
    }
    return false;
  }

  static bool _isLikelyAuthorCoverLine(String line) {
    if (line.length < 5 || line.length > 48) return false;
    if (RegExp(r'[0-9:;!?/|\\()\[\]{}]').hasMatch(line)) return false;
    final words = line.split(RegExp(r'\s+'));
    if (words.length < 2 || words.length > 4) return false;
    if (RegExp(r'^(?:o|a|os|as|um|uma)\s+', caseSensitive: false)
        .hasMatch(line)) {
      return false;
    }

    for (final w in words) {
      final cleanWord = w
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-záéíóúâêôãõç]', caseSensitive: false), '');
      if (cleanWord.isEmpty) continue;
      if (_nonAuthorCoverWords.contains(cleanWord)) return false;
    }

    var capitalizedWords = 0;
    for (final w in words) {
      final lower = w.toLowerCase();
      if (_lowercaseNameParticles.contains(lower)) continue;
      if (!RegExp(r'^[A-ZÁÉÍÓÚÂÊÔÃÕÇ]').hasMatch(w)) return false;
      capitalizedWords++;
    }
    return capitalizedWords >= 2;
  }

  static bool _isPlausibleFrontTitle(String line) {
    if (line.length < 3 || line.length > 110) return false;
    if (RegExp(r'^\d+$').hasMatch(line)) return false;
    if (RegExp(
      r'^[A-ZÁÉÍÓÚÂÊÔÃÕÇ]{2,}(?:\s+[A-ZÁÉÍÓÚÂÊÔÃÕÇ]{2,})*,\s*[A-ZÁÉÍÓÚÂÊÔÃÕÇ]',
    ).hasMatch(line)) {
      return false;
    }
    final lower = line.toLowerCase();
    if (lower.startsWith('isbn') ||
        lower.startsWith('copyright') ||
        lower.startsWith('dados internacionais') ||
        lower.startsWith('sumário') ||
        lower.startsWith('sumario')) {
      return false;
    }
    return RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(line);
  }

  static bool _looksLikeHumanName(
    String name, {
    bool allowSingleWord = false,
  }) {
    final words = name.split(RegExp(r'\s+'));
    final minWords = allowSingleWord ? 1 : 2;
    if (words.length < minWords || words.length > 5) return false;
    for (final w in words) {
      final clean = w.toLowerCase().replaceAll(RegExp(r'[^a-záéíóúâêôãõç]'), '');
      if (_nonAuthorCoverWords.contains(clean)) return false;
    }
    return true;
  }

  static String _capitalizeFirst(String lower) {
    if (lower.isEmpty) return lower;
    return lower[0].toUpperCase() + lower.substring(1);
  }
}

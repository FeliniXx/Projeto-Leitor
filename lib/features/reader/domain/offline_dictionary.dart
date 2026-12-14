import 'dart:math' as math;

import 'dictionaries/dictionary_models.dart';
import 'dictionaries/languages_glossary.dart';
import 'dictionaries/philosophy_glossary.dart';
import 'dictionaries/psychiatry_psychopathology_glossary.dart';
import 'dictionaries/psychology_glossary.dart';

export 'dictionaries/dictionary_models.dart';

class _MergedRecord {
  _MergedRecord({required this.headword});

  final String headword;
  final List<DictionarySense> senses = [];
}

/// 100% offline linguistic & terminological dictionary specialized in
/// Psicologia, Psiquiatria, Psicopatologia, Filosofia, Português, Inglês,
/// Latim, and Grego with inflection lemmatization, context domain ranking, and
/// fuzzy typo suggestions.
class OfflineDictionary {
  const OfflineDictionary._();

  static Map<String, _MergedRecord>? _indexCache;
  static List<({String normKey, String headword, Set<DictionaryDomain> domains})>?
      _suggestionCatalogCache;

  static Map<String, _MergedRecord> get _index {
    return _indexCache ??= _buildIndex();
  }

  static List<({String normKey, String headword, Set<DictionaryDomain> domains})>
      get _suggestionCatalog {
    if (_suggestionCatalogCache != null) return _suggestionCatalogCache!;
    final seenHeadwords = <String>{};
    final items =
        <({String normKey, String headword, Set<DictionaryDomain> domains})>[];
    for (final entry in _index.entries) {
      if (seenHeadwords.add(entry.value.headword)) {
        items.add((
          normKey: _normalizeKey(entry.value.headword),
          headword: entry.value.headword,
          domains: entry.value.senses.map((s) => s.domain).toSet(),
        ));
      }
    }
    _suggestionCatalogCache = items;
    return items;
  }

  static Map<String, _MergedRecord> _buildIndex() {
    final map = <String, _MergedRecord>{};

    void addRecords(List<DictionaryRecord> records) {
      for (final rec in records) {
        final primaryNorm = _normalizeKey(rec.headword);
        final merged = map.putIfAbsent(
          primaryNorm,
          () => _MergedRecord(headword: rec.headword),
        );
        for (final sense in rec.senses) {
          final alreadyExists = merged.senses.any(
            (s) => s.domain == sense.domain && s.definition == sense.definition,
          );
          if (!alreadyExists) {
            merged.senses.add(sense);
          }
        }
        for (final alias in rec.aliases) {
          final aliasNorm = _normalizeKey(alias);
          if (aliasNorm.isEmpty) continue;
          map.putIfAbsent(aliasNorm, () => merged);
          final asciiAlias = _normalizeKey(_transliterateGreek(alias));
          if (asciiAlias.isNotEmpty) {
            map.putIfAbsent(asciiAlias, () => merged);
          }
        }
      }
    }

    addRecords(kPsychologyGlossary);
    addRecords(kPsychiatryPsychopathologyGlossary);
    addRecords(kPhilosophyGlossary);
    addRecords(kLanguagesAndGeneralGlossary);
    return map;
  }

  /// Infers likely active domains from the book's title, tags, and passage excerpt.
  static Set<DictionaryDomain> inferDomainsFromContext({
    String? bookTitle,
    List<String> bookTags = const [],
    String? excerpt,
  }) {
    final joined = _foldDiacritics(
      [
        bookTitle ?? '',
        ...bookTags,
        excerpt ?? '',
      ].join(' ').toLowerCase(),
    );

    final domains = <DictionaryDomain>{};
    if (RegExp(r'psicolog|psicanal|jung|freud|terapia|cognitiv')
        .hasMatch(joined)) {
      domains.add(DictionaryDomain.psicologia);
    }
    if (RegExp(r'psiquiatr|psicofarm|transtorn|dsm|cid|clinico|medic')
        .hasMatch(joined)) {
      domains.add(DictionaryDomain.psiquiatria);
    }
    if (RegExp(r'psicopatolog|semiolog|delir|alucin|melancol|anedon')
        .hasMatch(joined)) {
      domains.add(DictionaryDomain.psicopatologia);
    }
    if (RegExp(r'filosof|metafis|epistem|ontolog|etic|aristotel|platao|kant|estoic')
        .hasMatch(joined)) {
      domains.add(DictionaryDomain.filosofia);
    }
    if (RegExp(r'latim|latin|escolastic|aquino|seneca|cogito')
        .hasMatch(joined)) {
      domains.add(DictionaryDomain.latim);
    }
    if (RegExp(r'greg|helen|atena|platao|aristotel').hasMatch(joined) ||
        RegExp(r'[\u0370-\u03FF\u1F00-\u1FFF]').hasMatch(excerpt ?? '')) {
      domains.add(DictionaryDomain.grego);
    }
    if (RegExp(r'\b(the|and|with|that|this|from|mind|insight|coping)\b')
        .hasMatch(joined)) {
      domains.add(DictionaryDomain.ingles);
    }
    return domains;
  }

  /// Looks up [rawTerm] locally using diacritic folding (Latin + polytonic Greek),
  /// Portuguese/English inflection lemmatization, and domain ranking.
  static DictionaryEntry lookup(
    String rawTerm, {
    Set<DictionaryDomain> preferredDomains = const {},
    DictionaryDomain? filterDomain,
  }) {
    final cleaned = rawTerm
        .trim()
        .replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '');
    if (cleaned.isEmpty) {
      return const DictionaryEntry(
        term: '',
        headword: '',
        partOfSpeech: 'consulta vazia',
        definition: 'Selecione ou digite uma palavra ou expressão do livro.',
        isFound: false,
      );
    }

    final normalized = _normalizeKey(cleaned);
    final transliterated = _normalizeKey(_transliterateGreek(cleaned));

    final candidateKeys = <String>{
      ..._candidatesFor(normalized),
      if (transliterated != normalized) ..._candidatesFor(transliterated),
    };

    for (final candidate in candidateKeys) {
      final hit = _index[candidate];
      if (hit == null || hit.senses.isEmpty) continue;

      final availableSenses = filterDomain == null
          ? hit.senses
          : hit.senses.where((s) => s.domain == filterDomain).toList();
      if (availableSenses.isEmpty) continue;

      final ranked = _rankSenses(
        availableSenses,
        preferredDomains: preferredDomains,
      );
      final primary = ranked.first;
      final secondary = ranked.length > 1
          ? List<DictionarySense>.unmodifiable(ranked.sublist(1))
          : const <DictionarySense>[];

      return DictionaryEntry(
        term: cleaned,
        headword: hit.headword,
        partOfSpeech: primary.partOfSpeech,
        definition: primary.definition,
        example: primary.example,
        isFound: true,
        domain: primary.domain,
        etymology: primary.etymology,
        secondarySenses: secondary,
      );
    }

    final suggestions = _findSuggestions(
      normalized,
      filterDomain: filterDomain,
    );

    return DictionaryEntry(
      term: cleaned,
      headword: cleaned,
      partOfSpeech: filterDomain == null
          ? 'termo do contexto'
          : 'não encontrado em ${filterDomain.label}',
      definition: filterDomain == null
          ? 'Termo não listado no glossário offline. Use "Perguntar ao Curador" abaixo para explicá-lo no contexto deste livro.'
          : 'Termo não encontrado especificamente em ${filterDomain.label}. Selecione "Todos" acima ou use "Perguntar ao Curador".',
      isFound: false,
      domain: filterDomain ?? DictionaryDomain.geral,
      suggestions: suggestions,
    );
  }

  static List<DictionarySense> _rankSenses(
    List<DictionarySense> senses, {
    required Set<DictionaryDomain> preferredDomains,
  }) {
    if (preferredDomains.isEmpty || senses.length <= 1) return senses;
    final copy = List<DictionarySense>.of(senses);
    copy.sort((a, b) {
      final aPref = preferredDomains.contains(a.domain) ? 0 : 1;
      final bPref = preferredDomains.contains(b.domain) ? 0 : 1;
      return aPref.compareTo(bPref);
    });
    return copy;
  }

  static List<String> _findSuggestions(
    String normQuery, {
    DictionaryDomain? filterDomain,
  }) {
    if (normQuery.length < 3) return const [];

    final scored = <({String headword, int score})>[];
    final maxDist = normQuery.length <= 5 ? 1 : 2;

    for (final item in _suggestionCatalog) {
      if (filterDomain != null && !item.domains.contains(filterDomain)) {
        continue;
      }
      if (item.normKey == normQuery) continue;

      if (item.normKey.startsWith(normQuery) ||
          (normQuery.length >= 4 && normQuery.startsWith(item.normKey))) {
        scored.add((headword: item.headword, score: 0));
        continue;
      }

      if ((item.normKey.length - normQuery.length).abs() > maxDist) continue;
      final dist = _levenshtein(normQuery, item.normKey);
      if (dist <= maxDist) {
        scored.add((headword: item.headword, score: dist));
      }
    }

    scored.sort((a, b) {
      final cmp = a.score.compareTo(b.score);
      if (cmp != 0) return cmp;
      return a.headword.compareTo(b.headword);
    });

    return scored.take(5).map((e) => e.headword).toList(growable: false);
  }

  static Iterable<String> _candidatesFor(String n) sync* {
    if (n.isEmpty) return;
    yield n;

    // Plural & nominal morphology in Portuguese.
    if (n.endsWith('coes') && n.length > 5) {
      yield '${n.substring(0, n.length - 4)}cao';
    }
    if (n.endsWith('soes') && n.length > 5) {
      yield '${n.substring(0, n.length - 4)}sao';
    }
    if (n.endsWith('oes') && n.length > 4) {
      yield '${n.substring(0, n.length - 3)}ao';
    }
    if (n.endsWith('aes') && n.length > 4) {
      yield '${n.substring(0, n.length - 3)}ao';
    }
    if (n.endsWith('ais') && n.length > 4) {
      yield '${n.substring(0, n.length - 3)}al';
    }
    if (n.endsWith('eis') && n.length > 4) {
      yield '${n.substring(0, n.length - 3)}el';
    }
    if (n.endsWith('ois') && n.length > 4) {
      yield '${n.substring(0, n.length - 3)}ol';
    }
    if (n.endsWith('is') && n.length > 4) {
      yield '${n.substring(0, n.length - 2)}il';
    }
    if (n.endsWith('es') && n.length > 4) {
      yield n.substring(0, n.length - 2);
    }
    if (n.endsWith('s') && n.length > 3) {
      yield n.substring(0, n.length - 1);
    }

    // Adverbs & feminine-to-masculine adjectives.
    if (n.endsWith('mente') && n.length > 6) {
      final stem = n.substring(0, n.length - 5);
      yield stem;
      if (stem.endsWith('a')) {
        yield '${stem.substring(0, stem.length - 1)}o';
      }
    }
    if (n.endsWith('icas') && n.length > 5) {
      yield '${n.substring(0, n.length - 4)}ico';
    }
    if (n.endsWith('ica') && n.length > 4) {
      yield '${n.substring(0, n.length - 3)}ico';
    }
    if (n.endsWith('as') && n.length > 4) {
      yield '${n.substring(0, n.length - 2)}o';
    }
    if (n.endsWith('a') && n.length > 4) {
      yield '${n.substring(0, n.length - 1)}o';
    }

    // Portuguese verbal lemmatization -> -ar / -er / -ir infinitives.
    const ptVerbEndings = [
      ('aram', ['ar']),
      ('eram', ['er']),
      ('iram', ['ir']),
      ('asse', ['ar']),
      ('esse', ['er']),
      ('isse', ['ir']),
      ('ando', ['ar']),
      ('endo', ['er']),
      ('indo', ['ir']),
      ('amos', ['ar']),
      ('emos', ['er']),
      ('imos', ['ir']),
      ('ava', ['ar']),
      ('ia', ['er', 'ir']),
      ('ado', ['ar']),
      ('ida', ['er', 'ir']),
      ('ido', ['er', 'ir']),
      ('am', ['ar']),
      ('em', ['er', 'ir']),
      ('ou', ['ar']),
      ('eu', ['er']),
      ('iu', ['ir']),
      ('a', ['ar']),
      ('e', ['er', 'ir']),
      ('o', ['ar', 'er', 'ir']),
    ];
    for (final (suffix, infinitives) in ptVerbEndings) {
      if (n.endsWith(suffix) && n.length - suffix.length >= 3) {
        final stem = n.substring(0, n.length - suffix.length);
        for (final inf in infinitives) {
          yield '$stem$inf';
        }
      }
    }

    // English inflections (-ing, -ed, -ies).
    if (n.endsWith('ing') && n.length > 5) {
      final stem = n.substring(0, n.length - 3);
      yield stem;
      yield '${stem}e';
    }
    if (n.endsWith('ed') && n.length > 4) {
      final stem = n.substring(0, n.length - 2);
      yield stem;
      yield '${stem}e';
    }
    if (n.endsWith('ies') && n.length > 4) {
      yield '${n.substring(0, n.length - 3)}y';
    }
  }

  static String _normalizeKey(String input) {
    final folded = _foldDiacritics(input.toLowerCase());
    return folded.replaceAll(RegExp(r'[\s\-]+'), '');
  }

  static String _foldDiacritics(String input) {
    const map = {
      // Latin
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'å': 'a',
      'é': 'e',
      'ê': 'e',
      'è': 'e',
      'ë': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
      'ñ': 'n',
      // Greek monotonic & polytonic
      'ά': 'α', 'ὰ': 'α', 'ἀ': 'α', 'ἁ': 'α', 'ἄ': 'α', 'ἅ': 'α', 'ἂ': 'α',
      'ἃ': 'α', 'ἆ': 'α', 'ἇ': 'α', 'ᾶ': 'α', 'ᾳ': 'α',
      'έ': 'ε', 'ὲ': 'ε', 'ἐ': 'ε', 'ἑ': 'ε', 'ἔ': 'ε', 'ἕ': 'ε', 'ἒ': 'ε',
      'ἓ': 'ε',
      'ή': 'η', 'ὴ': 'η', 'ἠ': 'η', 'ἡ': 'η', 'ἤ': 'η', 'ἥ': 'η', 'ἢ': 'η',
      'ἣ': 'η', 'ἦ': 'η', 'ἧ': 'η', 'ῆ': 'η', 'ῃ': 'η', 'ῄ': 'η', 'ῇ': 'η',
      'ί': 'ι', 'ὶ': 'ι', 'ϊ': 'ι', 'ΐ': 'ι', 'ἰ': 'ι', 'ἱ': 'ι', 'ἴ': 'ι',
      'ἵ': 'ι', 'ἶ': 'ι', 'ἷ': 'ι', 'ῖ': 'ι',
      'ό': 'ο', 'ὸ': 'ο', 'ὀ': 'ο', 'ὁ': 'ο', 'ὄ': 'ο', 'ὅ': 'ο', 'ὂ': 'ο',
      'ὃ': 'ο',
      'ύ': 'υ', 'ὺ': 'υ', 'ϋ': 'υ', 'ΰ': 'υ', 'ὐ': 'υ', 'ὑ': 'υ', 'ὔ': 'υ',
      'ὕ': 'υ', 'ὖ': 'υ', 'ὗ': 'υ', 'ῦ': 'υ',
      'ώ': 'ω', 'ὼ': 'ω', 'ὠ': 'ω', 'ὡ': 'ω', 'ὤ': 'ω', 'ὥ': 'ω', 'ὦ': 'ω',
      'ὧ': 'ω', 'ῶ': 'ω', 'ῳ': 'ω',
      'ῥ': 'ρ', 'ῤ': 'ρ',
      'ς': 'σ',
    };
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      buf.write(map[ch] ?? ch);
    }
    return buf.toString();
  }

  static String _transliterateGreek(String input) {
    final folded = _foldDiacritics(input.toLowerCase());
    const greekToLatin = {
      'α': 'a',
      'β': 'b',
      'γ': 'g',
      'δ': 'd',
      'ε': 'e',
      'ζ': 'z',
      'η': 'e',
      'θ': 'th',
      'ι': 'i',
      'κ': 'k',
      'λ': 'l',
      'μ': 'm',
      'ν': 'n',
      'ξ': 'x',
      'ο': 'o',
      'π': 'p',
      'ρ': 'r',
      'σ': 's',
      'τ': 't',
      'υ': 'u',
      'φ': 'ph',
      'χ': 'ch',
      'ψ': 'ps',
      'ω': 'o',
    };
    final buf = StringBuffer();
    for (var i = 0; i < folded.length; i++) {
      final ch = folded[i];
      buf.write(greekToLatin[ch] ?? ch);
    }
    return buf.toString();
  }

  static int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);
    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}

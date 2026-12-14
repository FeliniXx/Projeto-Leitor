/// Subject & language domains supported by the offline dictionary.
enum DictionaryDomain {
  psicologia,
  psiquiatria,
  psicopatologia,
  filosofia,
  portugues,
  ingles,
  latim,
  grego,
  geral;

  String get label {
    return switch (this) {
      DictionaryDomain.psicologia => 'Psicologia',
      DictionaryDomain.psiquiatria => 'Psiquiatria',
      DictionaryDomain.psicopatologia => 'Psicopatologia',
      DictionaryDomain.filosofia => 'Filosofia',
      DictionaryDomain.portugues => 'Português',
      DictionaryDomain.ingles => 'Inglês',
      DictionaryDomain.latim => 'Latim',
      DictionaryDomain.grego => 'Grego',
      DictionaryDomain.geral => 'Geral',
    };
  }

  String get shortLabel {
    return switch (this) {
      DictionaryDomain.psicologia => 'Psicologia',
      DictionaryDomain.psiquiatria => 'Psiquiatria',
      DictionaryDomain.psicopatologia => 'Psicopatologia',
      DictionaryDomain.filosofia => 'Filosofia',
      DictionaryDomain.portugues => 'Português',
      DictionaryDomain.ingles => 'Inglês',
      DictionaryDomain.latim => 'Latim',
      DictionaryDomain.grego => 'Grego',
      DictionaryDomain.geral => 'Geral',
    };
  }
}

/// One domain-specific sense for a dictionary headword.
class DictionarySense {
  const DictionarySense({
    required this.domain,
    required this.partOfSpeech,
    required this.definition,
    this.example,
    this.etymology,
  });

  final DictionaryDomain domain;
  final String partOfSpeech;
  final String definition;
  final String? example;
  final String? etymology;
}

/// Canonical dictionary entry storing one or more senses plus lookup aliases.
class DictionaryRecord {
  const DictionaryRecord({
    required this.headword,
    required this.senses,
    this.aliases = const [],
  });

  final String headword;
  final List<DictionarySense> senses;
  final List<String> aliases;
}

/// Resolved dictionary lookup result presented in [WordLookupSheet].
class DictionaryEntry {
  const DictionaryEntry({
    required this.term,
    required this.headword,
    required this.partOfSpeech,
    required this.definition,
    this.example,
    this.isFound = true,
    this.domain = DictionaryDomain.geral,
    this.etymology,
    this.secondarySenses = const [],
    this.suggestions = const [],
  });

  final String term;
  final String headword;
  final String partOfSpeech;
  final String definition;
  final String? example;
  final bool isFound;
  final DictionaryDomain domain;
  final String? etymology;
  final List<DictionarySense> secondarySenses;
  final List<String> suggestions;
}

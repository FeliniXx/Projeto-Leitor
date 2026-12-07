/// Result of looking up a selected word or term in the local offline dictionary.
class DictionaryEntry {
  const DictionaryEntry({
    required this.term,
    required this.headword,
    required this.partOfSpeech,
    required this.definition,
    this.example,
    this.isFound = true,
  });

  final String term;
  final String headword;
  final String partOfSpeech;
  final String definition;
  final String? example;
  final bool isFound;
}

class _GlossaryRecord {
  const _GlossaryRecord(this.headword, this.pos, this.definition, [this.example]);
  final String headword;
  final String pos;
  final String definition;
  final String? example;
}

/// 100% offline dictionary for quick tap-to-define during reading without
/// requiring internet connectivity.
class OfflineDictionary {
  const OfflineDictionary._();

  static const Map<String, _GlossaryRecord> _entries = {
    'arquitetura': _GlossaryRecord(
      'arquitetura',
      'substantivo feminino',
      'Estrutura organizacional de um sistema e relação entre seus módulos e restrições.',
      'A arquitetura offline-first separa estado local e sincronização.',
    ),
    'epistemologia': _GlossaryRecord(
      'epistemologia',
      'substantivo feminino',
      'Ramo da filosofia que investiga a origem, validade, métodos e limites do conhecimento.',
      'A epistemologia científica analisa como hipóteses são testadas.',
    ),
    'heuristica': _GlossaryRecord(
      'heurística',
      'substantivo feminino',
      'Estratégia prática ou atalho cognitivo que orienta decisões rápidas sem garantir otimalidade.',
    ),
    'paradigma': _GlossaryRecord(
      'paradigma',
      'substantivo masculino',
      'Modelo ou conjunto de pressupostos que orienta uma comunidade científica ou técnica.',
    ),
    'entropia': _GlossaryRecord(
      'entropia',
      'substantivo feminino',
      'Medida de desordem de um sistema físico ou de incerteza informacional média.',
    ),
    'algoritmo': _GlossaryRecord(
      'algoritmo',
      'substantivo masculino',
      'Sequência finita e bem definida de passos executáveis para resolver um problema.',
    ),
    'latencia': _GlossaryRecord(
      'latência',
      'substantivo feminino',
      'Intervalo de tempo entre um estímulo ou requisição e o início efetivo da resposta.',
    ),
    'semantica': _GlossaryRecord(
      'semântica',
      'substantivo feminino',
      'Estudo do significado de palavras, frases e relações conceituais num contexto.',
    ),
    'lexico': _GlossaryRecord(
      'léxico',
      'substantivo masculino',
      'Repertório total de palavras e expressões disponíveis em uma língua ou domínio técnico.',
    ),
    'resiliencia': _GlossaryRecord(
      'resiliência',
      'substantivo feminino',
      'Capacidade de um sistema absorver falhas ou interrupções e retornar à operação normal.',
    ),
    'idempotente': _GlossaryRecord(
      'idempotente',
      'adjetivo',
      'Propriedade de uma operação que produz o mesmo efeito ao ser aplicada uma ou várias vezes.',
    ),
    'ontologia': _GlossaryRecord(
      'ontologia',
      'substantivo feminino',
      'Estudo do ser e da classificação estruturada de entidades, categorias e relações.',
    ),
    'hermeneutica': _GlossaryRecord(
      'hermenêutica',
      'substantivo feminino',
      'Teoria e método de interpretação crítica de textos filosóficos, históricos ou jurídicos.',
    ),
    'pragmatico': _GlossaryRecord(
      'pragmático',
      'adjetivo',
      'Orientado para consequências práticas, aplicabilidade e resultados concretos.',
    ),
    'socratico': _GlossaryRecord(
      'socrático',
      'adjetivo',
      'Relativo ao método de diálogo baseado em perguntas que conduzem à descoberta conceitual.',
    ),
    'metafora': _GlossaryRecord(
      'metáfora',
      'substantivo feminino',
      'Figura de linguagem que transfere o sentido de um domínio a outro por analogia implícita.',
    ),
    'sinopse': _GlossaryRecord(
      'sinopse',
      'substantivo feminino',
      'Visão geral condensada que reúne os pontos essenciais de uma obra ou argumento.',
    ),
    'indexacao': _GlossaryRecord(
      'indexação',
      'substantivo feminino',
      'Organização estruturada de termos e vetores para acelerar buscas e recuperação de trechos.',
    ),
    'offline': _GlossaryRecord(
      'offline',
      'adjetivo / advérbio',
      'Modo de operação integralmente local no dispositivo, sem dependência de conexão de rede.',
    ),
    'cache': _GlossaryRecord(
      'cache',
      'substantivo masculino',
      'Armazenamento local intermediário de acesso rápido usado para reutilizar dados já obtidos.',
    ),
    'tradeoff': _GlossaryRecord(
      'trade-off',
      'substantivo masculino',
      'Relação de compromisso em que melhorar um atributo exige ceder parcialmente em outro.',
    ),
  };

  /// Looks up [rawTerm] locally with accent folding and simple plural/adverb normalization.
  static DictionaryEntry lookup(String rawTerm) {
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

    final normalized = _foldAccents(cleaned.toLowerCase()).replaceAll('-', '');
    for (final candidate in _candidatesFor(normalized)) {
      final hit = _entries[candidate];
      if (hit != null) {
        return DictionaryEntry(
          term: cleaned,
          headword: hit.headword,
          partOfSpeech: hit.pos,
          definition: hit.definition,
          example: hit.example,
          isFound: true,
        );
      }
    }

    return DictionaryEntry(
      term: cleaned,
      headword: cleaned,
      partOfSpeech: 'termo do contexto',
      definition:
          'Termo não listado no glossário compacto offline. Use "Perguntar ao Curador" abaixo para explicá-lo no contexto deste livro.',
      isFound: false,
    );
  }

  static Iterable<String> _candidatesFor(String n) sync* {
    yield n;
    if (n.endsWith('coes')) {
      yield '${n.substring(0, n.length - 4)}cao';
    }
    if (n.endsWith('es') && n.length > 4) {
      yield n.substring(0, n.length - 2);
    }
    if (n.endsWith('s') && n.length > 3) {
      yield n.substring(0, n.length - 1);
    }
    if (n.endsWith('mente') && n.length > 6) {
      yield n.substring(0, n.length - 5);
    }
    if (n.endsWith('a') && n.length > 4) {
      yield '${n.substring(0, n.length - 1)}o';
    }
  }

  static String _foldAccents(String input) {
    const map = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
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
    };
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      buf.write(map[ch] ?? ch);
    }
    return buf.toString();
  }
}

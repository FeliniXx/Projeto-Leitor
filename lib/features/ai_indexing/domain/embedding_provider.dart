import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Abstract interface for generating semantic dense embeddings for chunks & queries.
///
/// Swap seamlessly between offline deterministic embeddings, Gemini, or OpenAI.
abstract class EmbeddingProvider {
  const EmbeddingProvider();

  /// Model version identifier stored in `document_chunks.embedding_model`.
  String get modelId;

  /// Vector dimensionality (e.g. 384).
  int get dimensions;

  Future<Float32List> embed(String text);

  Future<List<Float32List>> embedBatch(List<String> texts) async {
    final out = <Float32List>[];
    for (final t in texts) {
      out.add(await embed(t));
    }
    return out;
  }
}

/// Vector math helpers for L2-normalized IEEE 754 `Float32List` SQLite BLOBs.
class VectorCodec {
  const VectorCodec._();

  static Float32List l2Normalize(Float32List vec) {
    var sumSq = 0.0;
    for (var i = 0; i < vec.length; i++) {
      final v = vec[i];
      sumSq += v * v;
    }
    if (sumSq <= 1e-12) return vec;
    final invNorm = 1.0 / math.sqrt(sumSq);
    final out = Float32List(vec.length);
    for (var i = 0; i < vec.length; i++) {
      out[i] = (vec[i] * invNorm).toDouble();
    }
    return out;
  }

  static Uint8List toBytes(Float32List vec) {
    final copy = Float32List.fromList(vec);
    return Uint8List.view(copy.buffer);
  }

  static Float32List fromBytes(Uint8List bytes) {
    if (bytes.lengthInBytes % 4 != 0) {
      return Float32List(0);
    }
    final byteData = ByteData.sublistView(bytes);
    final len = bytes.lengthInBytes ~/ 4;
    final out = Float32List(len);
    for (var i = 0; i < len; i++) {
      out[i] = byteData.getFloat32(i * 4, Endian.little);
    }
    return out;
  }

  /// Cosine similarity between two L2-normalized vectors reduces to a dot product.
  static double dotProduct(Float32List a, Float32List b) {
    final len = math.min(a.length, b.length);
    var sum = 0.0;
    for (var i = 0; i < len; i++) {
      sum += a[i] * b[i];
    }
    return sum;
  }
}

/// 100% offline 384-dimensional semantic embedding provider.
///
/// Combines:
/// 1. **Concept-cluster projection** (first 96 dims): bilingual PT/EN semantic
///    synonym groups (e.g. *offline/sem internet/desconectado/local*,
///    *armazenamento/banco/sqlite/persistência*, *caneta/stylus/tinta/rabisco*,
///    *arquitetura/camadas/modular/software*) so conceptual queries match relevant
///    passages even with **zero exact lexical overlap**.
/// 2. **Morphological stem + word-bigram + char-trigram feature hashing**
///    (remaining 288 dims): captures lexical & morphological similarity across
///    Portuguese and English without requiring network or external ONNX weights.
class LocalSemanticEmbeddingProvider extends EmbeddingProvider {
  const LocalSemanticEmbeddingProvider();

  static const int kDimensions = 384;
  static const int _conceptDims = 96;

  @override
  String get modelId => 'local-semantic-v1';

  @override
  int get dimensions => kDimensions;

  @override
  Future<Float32List> embed(String text) async => embedSync(text);

  @override
  Future<List<Float32List>> embedBatch(List<String> texts) async =>
      texts.map(embedSync).toList(growable: false);

  /// Synchronous embedding entry point safe for execution inside `Isolate.run`.
  static Float32List embedSync(String text) {
    final vec = Float32List(kDimensions);
    final folded = _foldAccents(text.toLowerCase());
    final tokens = folded
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2 && !_stopWords.contains(t))
        .toList();

    if (tokens.isEmpty) return vec;

    final stems = tokens.map(_stemToken).toList(growable: false);

    // 1. Bilingual concept projection (dims 0..95) with strong semantic weight.
    for (final token in tokens) {
      final stem = _stemToken(token);
      for (var c = 0; c < _conceptClusters.length; c++) {
        final cluster = _conceptClusters[c];
        if (cluster.contains(token) || cluster.contains(stem)) {
          final bucket = c % _conceptDims;
          vec[bucket] += 3.2;
        }
      }
    }

    // Also match multi-word phrases (e.g. "sem internet", "em voz alta", "banco de dados").
    for (var i = 0; i < tokens.length - 1; i++) {
      final phrase = '${tokens[i]} ${tokens[i + 1]}';
      for (var c = 0; c < _conceptPhrases.length; c++) {
        if (_conceptPhrases[c].contains(phrase)) {
          final bucket = c % _conceptDims;
          vec[bucket] += 4.0;
        }
      }
    }

    // 2. Signed feature hashing for stems, bigrams & char trigrams (dims 96..383).
    const hashSpan = kDimensions - _conceptDims;
    void addHashedFeature(String feat, double weight) {
      final h = _fnv1a(feat);
      final idx = _conceptDims + (h & 0x7FFFFFFF) % hashSpan;
      final sign = ((h >> 31) & 1) == 0 ? 1.0 : -1.0;
      vec[idx] += sign * weight;
    }

    for (var i = 0; i < stems.length; i++) {
      final stem = stems[i];
      addHashedFeature('w:$stem', 1.4);
      if (i + 1 < stems.length) {
        addHashedFeature('b:$stem|${stems[i + 1]}', 1.0);
      }
      if (stem.length >= 4) {
        for (var j = 0; j <= stem.length - 3; j++) {
          addHashedFeature('c:${stem.substring(j, j + 3)}', 0.35);
        }
      }
    }

    return VectorCodec.l2Normalize(vec);
  }

  static String _foldAccents(String input) {
    const map = <String, String>{
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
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
    };
    final sb = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }

  static String _stemToken(String token) {
    for (final suffix in const [
      'amentos',
      'imentos',
      'amento',
      'imento',
      'acoes',
      'icoes',
      'acao',
      'icao',
      'idades',
      'idade',
      'mente',
      'ando',
      'endo',
      'indo',
      'tion',
      'ment',
      'ness',
      'ing',
      'ies',
      'es',
      's',
    ]) {
      if (token.length > suffix.length + 3 && token.endsWith(suffix)) {
        return token.substring(0, token.length - suffix.length);
      }
    }
    return token;
  }

  static int _fnv1a(String s) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < s.length; i++) {
      hash ^= s.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  static const Set<String> _stopWords = {
    'de',
    'da',
    'do',
    'das',
    'dos',
    'em',
    'no',
    'na',
    'nos',
    'nas',
    'um',
    'uma',
    'uns',
    'umas',
    'que',
    'com',
    'por',
    'para',
    'como',
    'mais',
    'mas',
    'the',
    'and',
    'for',
    'with',
    'that',
    'this',
    'from',
    'into',
  };

  /// Domain & general semantic synonym clusters so queries without exact words
  /// land on the same semantic axes.
  static const List<Set<String>> _conceptClusters = [
    // 0: Offline / connectivity / local-first
    {
      'offline',
      'desconectado',
      'local',
      'cache',
      'autonomo',
      'rede',
      'internet',
      'conexao',
      'disconnected',
    },
    // 1: Persistence / database / storage
    {
      'banco',
      'dados',
      'sqlite',
      'drift',
      'tabela',
      'persistencia',
      'armazenamento',
      'guardar',
      'salvar',
      'gravar',
      'disco',
      'storage',
      'database',
      'fts5',
    },
    // 2: Software architecture / engineering / patterns
    {
      'arquitetura',
      'software',
      'camada',
      'camadas',
      'modular',
      'padrao',
      'padroes',
      'desacoplado',
      'componente',
      'clean',
      'design',
      'architecture',
      'pattern',
    },
    // 3: Stylus / S Pen / ink / drawing / annotations
    {
      'caneta',
      'stylus',
      'spen',
      'tinta',
      'traco',
      'escrita',
      'desenho',
      'rabisco',
      'anotacao',
      'anotacoes',
      'marcador',
      'grifar',
      'destaque',
      'postit',
      'nota',
    },
    // 4: Search / semantic retrieval / indexing
    {
      'busca',
      'buscar',
      'pesquisa',
      'pesquisar',
      'encontrar',
      'consulta',
      'semantica',
      'vetor',
      'vetores',
      'embedding',
      'embeddings',
      'bm25',
      'indice',
      'search',
    },
    // 5: Reading / books / library / shelves
    {
      'livro',
      'livros',
      'estante',
      'prateleira',
      'leitura',
      'pagina',
      'capitulo',
      'lombada',
      'capa',
      'biblioteca',
      'pdf',
      'reader',
      'book',
    },
    // 6: Audio / TTS / voice
    {
      'voz',
      'audio',
      'narracao',
      'narrador',
      'fala',
      'ouvir',
      'som',
      'tts',
      'clonagem',
      'speech',
      'voice',
    },
    // 7: Focus / Pomodoro / study attention
    {
      'foco',
      'concentracao',
      'pomodoro',
      'estudo',
      'estudar',
      'silenciar',
      'distracao',
      'distracoes',
      'temporizador',
      'dnd',
      'focus',
      'study',
    },
    // 8: Cloud sync / backup
    {
      'nuvem',
      'sincronizacao',
      'sincronizar',
      'drive',
      'onedrive',
      'dropbox',
      'backup',
      'remoto',
      'dispositivo',
      'cloud',
      'sync',
    },
    // 9: Philosophy / cognition / memory / learning
    {
      'mente',
      'cognicao',
      'memoria',
      'aprender',
      'aprendizado',
      'pensamento',
      'ideia',
      'conceito',
      'filosofia',
      'conhecimento',
      'sabedoria',
      'raciocinio',
    },
    // 10: History / society / economy
    {
      'historia',
      'historico',
      'sociedade',
      'economia',
      'politica',
      'cultura',
      'civilizacao',
      'humanidade',
      'mercado',
      'capital',
    },
    // 11: Science / math / physics / biology
    {
      'ciencia',
      'fisica',
      'quimica',
      'biologia',
      'matematica',
      'experimento',
      'teoria',
      'energia',
      'universo',
      'equacao',
      'calculo',
    },
    // 12: Fiction / narrative / literature
    {
      'romance',
      'conto',
      'personagem',
      'narrativa',
      'aventura',
      'enredo',
      'drama',
      'ficcao',
      'poesia',
      'literatura',
    },
  ];

  static const List<Set<String>> _conceptPhrases = [
    {'sem internet', 'modo aviao', 'sem rede'},
    {'banco dados', 'persistencia local', 'armazenamento local'},
    {'arquitetura limpa', 'engenharia software', 'padroes projeto'},
    {'caneta digital', 'escrita livre', 'marca texto'},
    {'busca semantica', 'pesquisa inteligente', 'recuperacao informacao'},
    {'estante virtual', 'habito leitura', 'marcador pagina'},
    {'voz alta', 'clonagem voz', 'sintese fala'},
    {'nao perturbe', 'sessao foco', 'gestao tempo'},
    {'sincronizacao nuvem', 'multiplos dispositivos', 'copia seguranca'},
  ];
}

/// Optional Gemini REST Embedding API adapter implementing [EmbeddingProvider].
class GeminiEmbeddingProvider extends EmbeddingProvider {
  GeminiEmbeddingProvider({
    required this.apiKey,
    this.model = 'text-embedding-004',
  });

  final String apiKey;
  final String model;

  @override
  String get modelId => 'gemini-$model';

  @override
  int get dimensions => 768;

  @override
  Future<Float32List> embed(String text) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:embedContent?key=$apiKey',
      );
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode({
          'content': {
            'parts': [
              {'text': text},
            ],
          },
        }),
      );
      final resp = await req.close();
      final body = await utf8.decodeStream(resp);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw HttpException('Gemini embedding error ${resp.statusCode}: $body');
      }
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final values =
          ((decoded['embedding'] as Map<String, dynamic>)['values'] as List)
              .cast<num>();
      final vec = Float32List(values.length);
      for (var i = 0; i < values.length; i++) {
        vec[i] = values[i].toDouble();
      }
      return VectorCodec.l2Normalize(vec);
    } finally {
      client.close();
    }
  }
}

/// Optional OpenAI REST Embedding API adapter implementing [EmbeddingProvider].
class OpenAiEmbeddingProvider extends EmbeddingProvider {
  OpenAiEmbeddingProvider({
    required this.apiKey,
    this.model = 'text-embedding-3-small',
  });

  final String apiKey;
  final String model;

  @override
  String get modelId => 'openai-$model';

  @override
  int get dimensions => 1536;

  @override
  Future<Float32List> embed(String text) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('https://api.openai.com/v1/embeddings');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $apiKey');
      req.write(jsonEncode({'model': model, 'input': text}));
      final resp = await req.close();
      final body = await utf8.decodeStream(resp);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw HttpException('OpenAI embedding error ${resp.statusCode}: $body');
      }
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final first = (decoded['data'] as List).first as Map<String, dynamic>;
      final values = (first['embedding'] as List).cast<num>();
      final vec = Float32List(values.length);
      for (var i = 0; i < values.length; i++) {
        vec[i] = values[i].toDouble();
      }
      return VectorCodec.l2Normalize(vec);
    } finally {
      client.close();
    }
  }
}

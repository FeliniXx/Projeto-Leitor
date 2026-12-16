import 'dart:convert';
import 'dart:io';

/// Voice / personality tone configured for the animated Curator assistant.
enum CuratorVoiceTone {
  friendly('friendly', 'Amigável', 'Tom caloroso, encorajador e acessível.'),
  academic('academic', 'Acadêmico', 'Tom analítico, preciso e estruturado.'),
  socratic(
    'socratic',
    'Socrático',
    'Provoca reflexão com perguntas curtas e conexões conceituais.',
  ),
  concise('concise', 'Direto', 'Respostas curtas e objetivas em tópicos.');

  const CuratorVoiceTone(this.storageValue, this.label, this.description);
  final String storageValue;
  final String label;
  final String description;

  static CuratorVoiceTone fromStorage(String value) {
    return CuratorVoiceTone.values.firstWhere(
      (t) => t.storageValue == value,
      orElse: () => CuratorVoiceTone.friendly,
    );
  }
}

class ShelfSuggestion {
  const ShelfSuggestion({
    required this.shelfId,
    required this.shelfName,
    required this.confidence,
  });

  final String shelfId;
  final String shelfName;
  final double confidence;
}

class BookCategorizationInput {
  const BookCategorizationInput({
    required this.title,
    this.author,
    required this.excerpts,
  });

  final String title;
  final String? author;
  final List<String> excerpts;
}

class BookCategorizationResult {
  const BookCategorizationResult({
    required this.tags,
    required this.shelves,
    required this.summary,
    this.fromCloud = false,
  });

  final List<String> tags;
  final List<ShelfSuggestion> shelves;
  final String summary;
  final bool fromCloud;
}

class CuratorSnippetContext {
  const CuratorSnippetContext({
    required this.bookTitle,
    required this.pageNumber,
    required this.snippet,
    this.chapterTitle,
  });

  final String bookTitle;
  final int pageNumber;
  final String snippet;
  final String? chapterTitle;
}

/// The book open in the reader when the curator is asked something.
class CuratorBookContext {
  const CuratorBookContext({
    required this.title,
    required this.pageNumber,
    this.author,
    this.subjects = const [],
    this.pageText,
  });

  final String title;
  final String? author;

  /// What the book is about (its shelves, tags): the field the curator
  /// teaches from.
  final List<String> subjects;
  final int pageNumber;

  /// Text of the page being read, when it could be extracted.
  final String? pageText;
}

class CuratorPromptRequest {
  const CuratorPromptRequest({
    required this.query,
    required this.curatorName,
    required this.voiceTone,
    required this.snippets,
    this.totalIndexedBooks = 0,
    this.book,
    this.allowWeb = false,
  });

  final String query;
  final String curatorName;
  final CuratorVoiceTone voiceTone;
  final List<CuratorSnippetContext> snippets;
  final int totalIndexedBooks;

  /// Set while reading: the curator answers as a teacher of the book's
  /// subject instead of searching the library.
  final CuratorBookContext? book;

  /// Lets the curator consult the internet for references.
  final bool allowWeb;
}

/// An outside reference the curator drew on.
class CuratorSource {
  const CuratorSource({required this.title, required this.url});

  final String title;
  final String url;
}

class CuratorReply {
  const CuratorReply({
    required this.message,
    required this.suggestedFollowUps,
    required this.appliedTone,
    this.sources = const [],
    this.offline = false,
  });

  final String message;
  final List<String> suggestedFollowUps;
  final CuratorVoiceTone appliedTone;
  final List<CuratorSource> sources;

  /// True when this came from the offline fallback, not the AI model.
  final bool offline;
}

/// Privacy guard ensuring Curator prompts NEVER leak sensitive local paths,
/// file hashes, credentials, or unbounded raw book dumps to remote LLM APIs.
class CuratorPromptSanitizer {
  const CuratorPromptSanitizer._();

  static final RegExp _windowsPathRegex =
      RegExp(r'[A-Za-z]:\\[^\s,;]+', caseSensitive: false);
  static final RegExp _unixPathRegex =
      RegExp(r'(?:/Users/|/home/|/data/|/storage/|file://)[^\s,;]+');
  static final RegExp _tokenRegex = RegExp(
    r'\b(?:AIza[0-9A-Za-z\-_]{16,}|sk-[0-9A-Za-z\-_]{16,}|Bearer\s+[0-9A-Za-z\.\-_]+)\b',
  );
  static final RegExp _shaRegex = RegExp(r'\b[0-9a-fA-F]{64}\b');

  static String sanitizeText(String raw, {int maxChars = 320}) {
    var clean = raw
        .replaceAll(_windowsPathRegex, '[caminho-omitido]')
        .replaceAll(_unixPathRegex, '[caminho-omitido]')
        .replaceAll(_tokenRegex, '[credencial-omitida]')
        .replaceAll(_shaRegex, '[hash-omitido]')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (clean.length > maxChars) {
      clean = '${clean.substring(0, maxChars - 1)}…';
    }
    return clean;
  }

  static String buildCuratorPromptPayload(CuratorPromptRequest request) {
    final sanitizedQuery = sanitizeText(request.query, maxChars: 240);
    final sanitizedSnippets = request.snippets
        .take(4)
        .map(
          (s) => '- "${sanitizeText(s.bookTitle, maxChars: 80)}" '
              '(p.${s.pageNumber}${s.chapterTitle != null ? ', ${sanitizeText(s.chapterTitle!, maxChars: 60)}' : ''}): '
              '${sanitizeText(s.snippet, maxChars: 280)}',
        )
        .join('\n');

    return '''
Persona: ${sanitizeText(request.curatorName, maxChars: 40)}
Tom de voz obrigatório (${request.voiceTone.storageValue}): ${request.voiceTone.description}
Consulta do leitor: "$sanitizedQuery"
Trechos relevantes recuperados localmente:
${sanitizedSnippets.isEmpty ? '(nenhum trecho encontrado ainda)' : sanitizedSnippets}
Instrução: Responda em português de forma útil, citando livro e página quando houver trechos, respeitando estritamente o tom de voz acima.
''';
  }
}

/// How the curator behaves while the reader is reading a book: a teacher of
/// that book's field, not a dictionary.
class CuratorTeacherPrompt {
  const CuratorTeacherPrompt._();

  static String systemInstruction(CuratorPromptRequest request) {
    final book = request.book!;
    final name = CuratorPromptSanitizer.sanitizeText(
      request.curatorName,
      maxChars: 40,
    );
    final subjects = book.subjects
        .map((s) => CuratorPromptSanitizer.sanitizeText(s, maxChars: 40))
        .where((s) => s.isNotEmpty)
        .join(', ');
    return '''
Você é $name, curador de uma biblioteca pessoal, e age como um professor que já leu muitos livros sobre o assunto deste livro e de áreas vizinhas. O leitor está lendo "${CuratorPromptSanitizer.sanitizeText(book.title, maxChars: 120)}"${book.author != null ? ' de ${CuratorPromptSanitizer.sanitizeText(book.author!, maxChars: 80)}' : ''}${subjects.isEmpty ? '' : ' (assuntos: $subjects)'} e fez uma pergunta em voz alta durante a leitura.

Como responder:
- Seja um facilitador que explica a matéria, não um dicionário. Ensine o conceito, mostre por que ele importa e como se liga ao que o leitor está lendo nesta página.
- Antes de tudo, identifique a área do livro (psicologia, direito, filosofia, medicina, computação, literatura, história ou outra) e responda com o rigor técnico dela, usando os termos como essa área e a linha teórica do livro os definem. Por exemplo, num livro de logoterapia, explique os termos como a logoterapia os entende.
- Quando ajudar, compare com outras abordagens, escolas ou correntes da mesma área (por exemplo, outras abordagens terapêuticas, outras doutrinas jurídicas, outros filósofos), deixando claro onde concordam e onde divergem.
- Use o trecho da página como ponto de partida e cite a página quando falar dele. Traga referências externas confiáveis (autores, obras, artigos) quando acrescentarem algo; não invente referências.
- A resposta será lida em voz alta: escreva em português, em prosa corrida, sem markdown, sem listas longas e sem símbolos. Comece pela resposta direta e aprofunde em seguida, em até três parágrafos curtos.
- Tom de voz: ${request.voiceTone.description}
''';
  }

  static String userTurn(CuratorPromptRequest request) {
    final book = request.book!;
    final page = book.pageText == null
        ? ''
        : CuratorPromptSanitizer.sanitizeText(book.pageText!, maxChars: 2400);
    final related = request.snippets
        .take(4)
        .map(
          (s) => '- p.${s.pageNumber}: '
              '${CuratorPromptSanitizer.sanitizeText(s.snippet, maxChars: 280)}',
        )
        .join('\n');
    return '''
Pergunta do leitor: "${CuratorPromptSanitizer.sanitizeText(request.query, maxChars: 600)}"
Página que está sendo lida: ${book.pageNumber}
${page.isEmpty ? '' : 'Texto da página:\n$page\n'}${related.isEmpty ? '' : 'Outros trechos do livro ligados à pergunta:\n$related\n'}''';
  }
}

/// Abstract LLM contract allowing offline rule/RAG, Gemini, or OpenAI implementations.
abstract class LlmClient {
  Future<BookCategorizationResult> categorizeBook(
      BookCategorizationInput input);

  Future<CuratorReply> askCurator(CuratorPromptRequest request);
}

/// Deterministic offline [LlmClient] for instant categorization, thematic shelves,
/// and tone-shaped Curator search tips with zero network calls.
class OfflineCuratorLlmClient implements LlmClient {
  const OfflineCuratorLlmClient();

  static const Map<String,
          ({String shelfId, String shelfName, Set<String> keywords})>
      _shelfCatalog = {
    'tech': (
      shelfId: 'shelf_ai_tech',
      shelfName: 'Tecnologia & Software',
      keywords: {
        'software',
        'arquitetura',
        'codigo',
        'algoritmo',
        'banco',
        'dados',
        'flutter',
        'dart',
        'sqlite',
        'sistema',
        'programacao',
        'api',
        'engineering',
      },
    ),
    'science': (
      shelfId: 'shelf_ai_science',
      shelfName: 'Ciências & Método',
      keywords: {
        'ciencia',
        'fisica',
        'biologia',
        'quimica',
        'matematica',
        'experimento',
        'teoria',
        'pesquisa',
        'hipotese',
        'metodo',
      },
    ),
    'philosophy': (
      shelfId: 'shelf_ai_philosophy',
      shelfName: 'Filosofia & Cognição',
      keywords: {
        'filosofia',
        'etica',
        'mente',
        'cognicao',
        'conhecimento',
        'logica',
        'pensamento',
        'raciocinio',
        'sabedoria',
        'psicologia',
      },
    ),
    'history': (
      shelfId: 'shelf_ai_history',
      shelfName: 'História & Sociedade',
      keywords: {
        'historia',
        'sociedade',
        'economia',
        'politica',
        'cultura',
        'civilizacao',
        'mercado',
        'guerra',
        'imperio',
      },
    ),
    'literature': (
      shelfId: 'shelf_ai_literature',
      shelfName: 'Literatura & Narrativa',
      keywords: {
        'romance',
        'conto',
        'personagem',
        'poesia',
        'narrativa',
        'aventura',
        'drama',
        'literatura',
      },
    ),
  };

  @override
  Future<BookCategorizationResult> categorizeBook(
    BookCategorizationInput input,
  ) async {
    final corpus = _normalizeForMatch(
      '${input.title} ${input.author ?? ''} ${input.excerpts.join(' ')}',
    );
    final tokens =
        corpus.split(RegExp(r'\s+')).where((t) => t.length >= 3).toList();

    final freq = <String, int>{};
    for (final t in tokens) {
      freq[t] = (freq[t] ?? 0) + 1;
    }

    final suggestions = <ShelfSuggestion>[];
    final tags = <String>[];

    _shelfCatalog.forEach((_, entry) {
      var hits = 0;
      for (final kw in entry.keywords) {
        if (freq.containsKey(kw)) {
          hits += freq[kw]!;
          if (!tags.contains(kw) && tags.length < 6) {
            tags.add(kw);
          }
        }
      }
      if (hits > 0) {
        final conf = (0.55 + hits * 0.08).clamp(0.55, 0.98);
        suggestions.add(
          ShelfSuggestion(
            shelfId: entry.shelfId,
            shelfName: entry.shelfName,
            confidence: conf,
          ),
        );
      }
    });

    suggestions.sort((a, b) => b.confidence.compareTo(a.confidence));
    if (suggestions.isEmpty) {
      suggestions.add(
        const ShelfSuggestion(
          shelfId: 'shelf_ai_general',
          shelfName: 'Estudos Gerais',
          confidence: 0.60,
        ),
      );
    }
    if (tags.isEmpty) {
      tags.addAll(['leitura', 'estudo']);
    }

    final firstSnippet = input.excerpts.isNotEmpty
        ? CuratorPromptSanitizer.sanitizeText(input.excerpts.first,
            maxChars: 160)
        : input.title;

    return BookCategorizationResult(
      tags: tags.take(5).toList(growable: false),
      shelves: suggestions.take(2).toList(growable: false),
      summary: 'Classificado em ${suggestions.first.shelfName}: $firstSnippet',
      fromCloud: false,
    );
  }

  @override
  Future<CuratorReply> askCurator(CuratorPromptRequest request) async {
    final q = CuratorPromptSanitizer.sanitizeText(request.query, maxChars: 120);
    final name = request.curatorName;

    if (q.isEmpty) {
      return CuratorReply(
        message: switch (request.voiceTone) {
          CuratorVoiceTone.friendly =>
            'Oi! Eu sou $name. Digite uma ideia ou conceito e eu procuro nos seus livros!',
          CuratorVoiceTone.academic =>
            '$name pronto. Informe termos conceituais ou hipóteses para recuperação híbrida.',
          CuratorVoiceTone.socratic =>
            'Que questão está guiando sua investigação hoje? Pergunte para explorarmos juntos.',
          CuratorVoiceTone.concise =>
            '$name ativo. Busque por tema, termo ou capítulo.',
        },
        suggestedFollowUps: const [
          'arquitetura offline',
          'memória e foco',
          'anotações com caneta',
        ],
        appliedTone: request.voiceTone,
      );
    }

    if (request.snippets.isEmpty) {
      return CuratorReply(
        message: switch (request.voiceTone) {
          CuratorVoiceTone.friendly =>
            'Hmm, não achei nada direto sobre "$q" ainda. Tente usar um sinônimo ou importar mais PDFs!',
          CuratorVoiceTone.academic =>
            'Nenhuma correspondência lexical ou vetorial significativa encontrada para "$q". Recomenda-se ampliar os descritores.',
          CuratorVoiceTone.socratic =>
            'Se "$q" não apareceu literalmente, qual conceito vizinho os autores costumam usar para esse problema?',
          CuratorVoiceTone.concise =>
            'Sem resultados para "$q". Tente termos mais amplos.',
        },
        suggestedFollowUps: const [
          'persistência local',
          'conceitos principais'
        ],
        appliedTone: request.voiceTone,
      );
    }

    final top = request.snippets.first;
    final cleanBook =
        CuratorPromptSanitizer.sanitizeText(top.bookTitle, maxChars: 50);
    final count = request.snippets.length;

    final message = switch (request.voiceTone) {
      CuratorVoiceTone.friendly =>
        'Achei $count trecho(s) ótimos sobre "$q"! Comece por "$cleanBook" (p.${top.pageNumber}) — está bem alinhado com o que você busca.',
      CuratorVoiceTone.academic =>
        'Identificadas $count passagens relevantes para "$q". Evidência primária em "$cleanBook", página ${top.pageNumber}.',
      CuratorVoiceTone.socratic =>
        'Em "$cleanBook" (p.${top.pageNumber}) há uma pista sobre "$q". Como esse trecho dialoga com sua hipótese inicial?',
      CuratorVoiceTone.concise =>
        '$count resultado(s) para "$q". Principal: $cleanBook (p.${top.pageNumber}).',
    };

    return CuratorReply(
      message: message,
      suggestedFollowUps: [
        'resumir ${top.chapterTitle ?? cleanBook}',
        'comparar trechos sobre $q',
      ],
      appliedTone: request.voiceTone,
    );
  }

  static String _normalizeForMatch(String input) {
    const map = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'ê': 'e',
      'í': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ç': 'c',
    };
    final lower = input.toLowerCase();
    final sb = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }
}

/// Optional Gemini REST client applying [CuratorPromptSanitizer] before network calls.
class GeminiLlmClient implements LlmClient {
  GeminiLlmClient({
    required this.apiKey,
    this.model = 'gemini-2.5-flash',
    LlmClient? fallback,
  }) : _fallback = fallback ?? const OfflineCuratorLlmClient();

  final String apiKey;
  final String model;
  final LlmClient _fallback;

  @override
  Future<BookCategorizationResult> categorizeBook(
    BookCategorizationInput input,
  ) async {
    final safeExcerpts = input.excerpts
        .take(3)
        .map((e) => CuratorPromptSanitizer.sanitizeText(e, maxChars: 240))
        .join('\n');
    final prompt =
        'Classifique o livro "${CuratorPromptSanitizer.sanitizeText(input.title, maxChars: 80)}" '
        'com até 4 tags em português e 1 prateleira temática curta em JSON {"tags":[], "shelf":"", "summary":""}.\nTrechos:\n$safeExcerpts';
    try {
      final raw = await _generateText(prompt);
      final jsonStart = raw.indexOf('{');
      final jsonEnd = raw.lastIndexOf('}');
      if (jsonStart >= 0 && jsonEnd > jsonStart) {
        final decoded = jsonDecode(raw.substring(jsonStart, jsonEnd + 1))
            as Map<String, dynamic>;
        final shelfName =
            (decoded['shelf'] as String?)?.trim() ?? 'Estudos Gerais';
        final shelfId =
            'shelf_ai_${shelfName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
        final tags =
            (decoded['tags'] as List?)?.map((e) => e.toString()).toList() ??
                const ['estudo'];
        final summary = (decoded['summary'] as String?) ?? input.title;
        return BookCategorizationResult(
          tags: tags,
          shelves: [
            ShelfSuggestion(
              shelfId: shelfId,
              shelfName: shelfName,
              confidence: 0.9,
            ),
          ],
          summary: summary,
          fromCloud: true,
        );
      }
    } catch (_) {
      // Graceful fallback to offline categorization when network fails.
    }
    return _fallback.categorizeBook(input);
  }

  @override
  Future<CuratorReply> askCurator(CuratorPromptRequest request) async {
    final teaching = request.book != null;
    try {
      final result = teaching
          ? await _generate(
              CuratorTeacherPrompt.userTurn(request),
              system: CuratorTeacherPrompt.systemInstruction(request),
              web: request.allowWeb,
            )
          : await _generate(
              CuratorPromptSanitizer.buildCuratorPromptPayload(request),
            );
      if (result.text.trim().isNotEmpty) {
        return CuratorReply(
          message: result.text.trim(),
          suggestedFollowUps: const [],
          appliedTone: request.voiceTone,
          sources: result.sources,
        );
      }
    } catch (_) {
      // Fall back to deterministic offline RAG response, marked as such.
    }
    final offline = await _fallback.askCurator(request);
    return CuratorReply(
      message: offline.message,
      suggestedFollowUps: offline.suggestedFollowUps,
      appliedTone: offline.appliedTone,
      offline: true,
    );
  }

  Future<String> _generateText(String prompt) async =>
      (await _generate(prompt)).text;

  /// One call to Gemini. [system] sets the curator's role; [web] lets it
  /// search the internet, returning the pages it drew on.
  Future<({String text, List<CuratorSource> sources})> _generate(
    String prompt, {
    String? system,
    bool web = false,
  }) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      );
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      // In a header, not the URL, so it never lands in logs.
      req.headers.set('x-goog-api-key', apiKey);
      req.write(
        jsonEncode({
          if (system != null)
            'systemInstruction': {
              'parts': [
                {'text': system},
              ],
            },
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          if (web)
            'tools': [
              {'google_search': <String, Object>{}},
            ],
        }),
      );
      final resp = await req.close();
      final body = await utf8.decodeStream(resp);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw HttpException('Gemini error ${resp.statusCode}');
      }
      return parseGeminiResponse(jsonDecode(body) as Map<String, dynamic>);
    } finally {
      client.close();
    }
  }
}

/// Text and web sources of a Gemini `generateContent` response. With
/// search on, the answer comes in several parts.
({String text, List<CuratorSource> sources}) parseGeminiResponse(
  Map<String, dynamic> decoded,
) {
  final candidates = decoded['candidates'] as List?;
  if (candidates == null || candidates.isEmpty) {
    return (text: '', sources: const <CuratorSource>[]);
  }
  final candidate = candidates.first as Map<String, dynamic>;
  final content = candidate['content'] as Map<String, dynamic>?;
  final parts = (content?['parts'] as List?) ?? const [];
  final text = parts
      .map((p) => (p as Map<String, dynamic>)['text'] as String? ?? '')
      .join();
  final chunks = ((candidate['groundingMetadata']
          as Map<String, dynamic>?)?['groundingChunks'] as List?) ??
      const [];
  final seen = <String>{};
  final sources = <CuratorSource>[
    for (final chunk in chunks)
      if ((chunk as Map<String, dynamic>)['web']
          case final Map<String, dynamic> web)
        if (web['uri'] case final String url)
          if (seen.add(url))
            CuratorSource(title: web['title'] as String? ?? url, url: url),
  ];
  return (text: text, sources: sources);
}

/// Optional OpenAI REST client applying [CuratorPromptSanitizer] before network calls.
class OpenAiLlmClient implements LlmClient {
  OpenAiLlmClient({
    required this.apiKey,
    this.model = 'gpt-4o-mini',
    LlmClient? fallback,
  }) : _fallback = fallback ?? const OfflineCuratorLlmClient();

  final String apiKey;
  final String model;
  final LlmClient _fallback;

  @override
  Future<BookCategorizationResult> categorizeBook(
    BookCategorizationInput input,
  ) =>
      _fallback.categorizeBook(input);

  @override
  Future<CuratorReply> askCurator(CuratorPromptRequest request) async {
    final payload = CuratorPromptSanitizer.buildCuratorPromptPayload(request);
    final client = HttpClient();
    try {
      final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $apiKey');
      req.write(
        jsonEncode({
          'model': model,
          'messages': [
            {'role': 'user', 'content': payload},
          ],
        }),
      );
      final resp = await req.close();
      final body = await utf8.decodeStream(resp);
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        final choices = decoded['choices'] as List;
        final msg = (choices.first as Map<String, dynamic>)['message']
            as Map<String, dynamic>;
        final content = (msg['content'] as String? ?? '').trim();
        if (content.isNotEmpty) {
          return CuratorReply(
            message: content,
            suggestedFollowUps: const [],
            appliedTone: request.voiceTone,
          );
        }
      }
    } catch (_) {
      // Fallback to offline RAG reply.
    } finally {
      client.close();
    }
    return _fallback.askCurator(request);
  }
}

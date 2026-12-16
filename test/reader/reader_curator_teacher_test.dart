import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/features/ai_indexing/domain/llm_client.dart';
import 'package:projeto_leitor/features/reader/application/reader_voice_channel.dart';

CuratorPromptRequest _request({String? pageText}) => CuratorPromptRequest(
      query: 'O que é vontade de sentido?',
      curatorName: 'Bibliotecária',
      voiceTone: CuratorVoiceTone.academic,
      snippets: const [
        CuratorSnippetContext(
          bookTitle: 'Em busca de sentido',
          pageNumber: 42,
          snippet: 'A vontade de sentido é a motivação primária.',
        ),
      ],
      book: CuratorBookContext(
        title: 'Em busca de sentido',
        author: 'Viktor Frankl',
        subjects: const ['Psicologia', 'logoterapia'],
        pageNumber: 12,
        pageText: pageText,
      ),
      allowWeb: true,
    );

void main() {
  group('CuratorTeacherPrompt', () {
    test('teaches from the book\'s field and compares approaches', () {
      final system = CuratorTeacherPrompt.systemInstruction(_request());
      expect(system, contains('professor'));
      expect(system, contains('Em busca de sentido'));
      expect(system, contains('Viktor Frankl'));
      expect(system, contains('Psicologia, logoterapia'));
      expect(system, contains('compare com outras abordagens'));
      expect(system, contains('não um dicionário'));
      expect(system, contains('lida em voz alta'));
      expect(system, contains(CuratorVoiceTone.academic.description));
    });

    test('sends the question, the page and related passages', () {
      final turn = CuratorTeacherPrompt.userTurn(
        _request(pageText: 'O homem busca sentido. C:\\Users\\x\\livro.pdf'),
      );
      expect(turn, contains('O que é vontade de sentido?'));
      expect(turn, contains('Página que está sendo lida: 12'));
      expect(turn, contains('O homem busca sentido.'));
      expect(turn, contains('p.42'));
      // Local paths never leave the device.
      expect(turn, isNot(contains('C:\\Users')));
    });

    test('a page without text is left out', () {
      final turn = CuratorTeacherPrompt.userTurn(_request());
      expect(turn, isNot(contains('Texto da página')));
    });
  });

  group('parseGeminiResponse', () {
    test('joins the answer parts and keeps each web source once', () {
      final result = parseGeminiResponse({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': 'Primeira parte. '},
                {'text': 'Segunda parte.'},
              ],
            },
            'groundingMetadata': {
              'groundingChunks': [
                {
                  'web': {'uri': 'https://a.org/x', 'title': 'Artigo A'},
                },
                {
                  'web': {'uri': 'https://a.org/x', 'title': 'Artigo A'},
                },
                {
                  'web': {'uri': 'https://b.org/y'},
                },
              ],
            },
          },
        ],
      });
      expect(result.text, 'Primeira parte. Segunda parte.');
      expect(result.sources.map((s) => s.url), [
        'https://a.org/x',
        'https://b.org/y',
      ]);
      expect(result.sources.last.title, 'https://b.org/y');
    });

    test('no candidates gives an empty answer', () {
      final result = parseGeminiResponse(const {'candidates': []});
      expect(result.text, isEmpty);
      expect(result.sources, isEmpty);
    });
  });

  test('a question said aloud goes to the open reader', () async {
    final channel = ReaderVoiceChannel();
    expect(channel.hasReader, isFalse);
    channel.attach();
    expect(channel.hasReader, isTrue);
    final heard = <String>[];
    final sub = channel.questions.listen(heard.add);
    channel.ask('explique este conceito');
    await Future<void>.delayed(Duration.zero);
    expect(heard, ['explique este conceito']);
    channel.detach();
    channel.detach();
    expect(channel.hasReader, isFalse);
    await sub.cancel();
    await channel.dispose();
  });
}

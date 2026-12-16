import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../ai_indexing/domain/llm_client.dart';

/// The curator answering, over the page, a question about the book being
/// read: as a teacher of the book's subject, with the page as its starting
/// point and the internet for references. The answer is also read aloud.
class ReaderCuratorSheet extends ConsumerStatefulWidget {
  const ReaderCuratorSheet({
    super.key,
    required this.bookId,
    required this.bookTitle,
    required this.pageNumber,
    required this.loadPageText,
    this.author,
    this.initialQuestion,
    this.speakAnswer = true,
  });

  final String bookId;
  final String bookTitle;
  final String? author;
  final int pageNumber;

  /// Text of the page being read, or null when it has none.
  final Future<String?> Function() loadPageText;

  /// Said aloud with the call; asked at once when not empty.
  final String? initialQuestion;
  final bool speakAnswer;

  @override
  ConsumerState<ReaderCuratorSheet> createState() => _ReaderCuratorSheetState();
}

class _ReaderCuratorSheetState extends ConsumerState<ReaderCuratorSheet> {
  late final TextEditingController _question =
      TextEditingController(text: widget.initialQuestion?.trim() ?? '');
  bool _asking = false;
  bool _speaking = false;
  CuratorReply? _reply;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_question.text.isNotEmpty) {
      unawaited(Future<void>.microtask(_ask));
    }
  }

  @override
  void dispose() {
    if (_speaking) unawaited(ref.read(ttsBridgeProvider).stop());
    _question.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final question = _question.text.trim();
    if (question.isEmpty || _asking) return;
    setState(() {
      _asking = true;
      _error = null;
      _reply = null;
    });
    try {
      final profile = ref.read(curatorProfileProvider).value ??
          await ref.read(curatorDaoProvider).getProfile();
      final pageText = await widget.loadPageText();
      final subjects =
          await ref.read(booksDaoProvider).subjectsOfBook(widget.bookId);
      final hits = await ref.read(hybridSearchEngineProvider).search(
            question,
            bookId: widget.bookId,
            limit: 4,
          );
      final reply = await ref.read(llmClientProvider).askCurator(
            CuratorPromptRequest(
              query: question,
              curatorName: profile?.name ?? 'Curador',
              voiceTone: profile != null
                  ? CuratorVoiceTone.fromStorage(profile.voiceTone)
                  : CuratorVoiceTone.friendly,
              snippets: [
                for (final hit in hits)
                  CuratorSnippetContext(
                    bookTitle: hit.bookTitle,
                    pageNumber: hit.pageNumber,
                    chapterTitle: hit.chapterTitle,
                    snippet: hit.snippet,
                  ),
              ],
              totalIndexedBooks: 1,
              book: CuratorBookContext(
                title: widget.bookTitle,
                author: widget.author,
                subjects: subjects,
                pageNumber: widget.pageNumber,
                pageText: pageText,
              ),
              allowWeb: true,
            ),
          );
      if (!mounted) return;
      setState(() => _reply = reply);
      if (widget.speakAnswer) unawaited(_speak(reply.message));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Não consegui consultar o curador: $e');
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  Future<void> _speak(String text) async {
    final tts = ref.read(ttsBridgeProvider);
    setState(() => _speaking = true);
    try {
      await tts.speak(text, language: 'pt-BR');
    } catch (_) {
      // Reading aloud is a bonus: the answer stays on screen.
    } finally {
      if (mounted) setState(() => _speaking = false);
    }
  }

  Future<void> _stopSpeaking() async {
    await ref.read(ttsBridgeProvider).stop();
    if (mounted) setState(() => _speaking = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reply = _reply;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Curador · ${widget.bookTitle}, p. ${widget.pageNumber}',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('reader-curator-question'),
                  controller: _question,
                  autofocus: _question.text.isEmpty,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => unawaited(_ask()),
                  decoration: InputDecoration(
                    hintText: 'Pergunte sobre o que está lendo',
                    suffixIcon: IconButton(
                      key: const ValueKey('reader-curator-ask'),
                      tooltip: 'Perguntar',
                      icon: const Icon(Icons.send),
                      onPressed: _asking ? null : () => unawaited(_ask()),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_asking)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                if (reply != null) ...[
                  if (reply.offline)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Sem conexão com a IA: resposta feita só com o livro.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  SelectableText(
                    reply.message,
                    key: const ValueKey('reader-curator-answer'),
                    style: theme.textTheme.bodyLarge,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('reader-curator-voice'),
                      onPressed: _speaking
                          ? () => unawaited(_stopSpeaking())
                          : () => unawaited(_speak(reply.message)),
                      icon: Icon(_speaking ? Icons.stop : Icons.volume_up),
                      label: Text(_speaking ? 'Parar' : 'Ouvir'),
                    ),
                  ),
                  if (reply.sources.isNotEmpty) ...[
                    Text('Fontes', style: theme.textTheme.labelLarge),
                    for (final source in reply.sources)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.public, size: 18),
                        title: Text(
                          source.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          Uri.tryParse(source.url)?.host ?? source.url,
                        ),
                        trailing: const Icon(Icons.copy, size: 16),
                        onTap: () {
                          unawaited(
                            Clipboard.setData(ClipboardData(text: source.url)),
                          );
                          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                            const SnackBar(content: Text('Link copiado')),
                          );
                        },
                      ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

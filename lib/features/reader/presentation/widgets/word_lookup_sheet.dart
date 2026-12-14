import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/theme/reading_themes.dart';
import '../../../ai_indexing/domain/llm_client.dart';
import '../../domain/offline_dictionary.dart';

/// Quick offline dictionary sheet with an optional contextual "Perguntar ao Curador"
/// action grounded in the active book's chunks and saved Curator voice tone.
class WordLookupSheet extends ConsumerStatefulWidget {
  const WordLookupSheet({
    super.key,
    required this.bookId,
    required this.bookTitle,
    required this.currentPage,
    required this.selectedTerm,
    this.contextExcerpt,
    this.bookTags = const [],
    this.onJumpToPage,
  });

  final String bookId;
  final String bookTitle;
  final int currentPage;
  final String selectedTerm;
  final String? contextExcerpt;
  final List<String> bookTags;
  final ValueChanged<int>? onJumpToPage;

  @override
  ConsumerState<WordLookupSheet> createState() => _WordLookupSheetState();
}

class _WordLookupSheetState extends ConsumerState<WordLookupSheet> {
  static const List<DictionaryDomain> _domainChipOrder = [
    DictionaryDomain.psicologia,
    DictionaryDomain.psiquiatria,
    DictionaryDomain.psicopatologia,
    DictionaryDomain.filosofia,
    DictionaryDomain.portugues,
    DictionaryDomain.ingles,
    DictionaryDomain.latim,
    DictionaryDomain.grego,
  ];

  late final TextEditingController _termController;
  late final Set<DictionaryDomain> _preferredDomains;
  DictionaryDomain? _selectedDomain;
  late DictionaryEntry _entry;
  bool _loadingCurator = false;
  CuratorReply? _curatorReply;
  List<({int pageNumber, String? chapter})> _citations = const [];
  String? _curatorError;

  @override
  void initState() {
    super.initState();
    _termController = TextEditingController(text: widget.selectedTerm.trim());
    _preferredDomains = OfflineDictionary.inferDomainsFromContext(
      bookTitle: widget.bookTitle,
      bookTags: widget.bookTags,
      excerpt: widget.contextExcerpt,
    );
    _entry = OfflineDictionary.lookup(
      _termController.text,
      preferredDomains: _preferredDomains,
      filterDomain: _selectedDomain,
    );
  }

  @override
  void dispose() {
    _termController.dispose();
    super.dispose();
  }

  void _refreshLookup(String raw) {
    setState(() {
      _entry = OfflineDictionary.lookup(
        raw,
        preferredDomains: _preferredDomains,
        filterDomain: _selectedDomain,
      );
      _curatorReply = null;
      _citations = const [];
      _curatorError = null;
    });
  }

  void _selectDomain(DictionaryDomain? domain) {
    setState(() {
      _selectedDomain = domain;
      _entry = OfflineDictionary.lookup(
        _termController.text,
        preferredDomains: _preferredDomains,
        filterDomain: _selectedDomain,
      );
    });
  }

  Future<void> _askCurator() async {
    final term = _termController.text.trim();
    if (term.isEmpty) return;

    setState(() {
      _loadingCurator = true;
      _curatorError = null;
    });

    try {
      final profile = ref.read(curatorProfileProvider).value ??
          await ref.read(curatorDaoProvider).getProfile();
      final voiceTone = profile != null
          ? CuratorVoiceTone.fromStorage(profile.voiceTone)
          : CuratorVoiceTone.friendly;
      final curatorName = profile?.name ?? 'Curador';

      final searchEngine = ref.read(hybridSearchEngineProvider);
      final hits = await searchEngine.search(
        term,
        bookId: widget.bookId,
        limit: 4,
      );

      final snippets = <CuratorSnippetContext>[
        if (widget.contextExcerpt != null &&
            widget.contextExcerpt!.trim().isNotEmpty)
          CuratorSnippetContext(
            bookTitle: widget.bookTitle,
            pageNumber: widget.currentPage,
            snippet: widget.contextExcerpt!.trim(),
          ),
        for (final hit in hits)
          CuratorSnippetContext(
            bookTitle: hit.bookTitle,
            pageNumber: hit.pageNumber,
            chapterTitle: hit.chapterTitle,
            snippet: hit.snippet,
          ),
      ];

      final llmClient = ref.read(llmClientProvider);
      final reply = await llmClient.askCurator(
        CuratorPromptRequest(
          query:
              'Explique "$term" no contexto de "${widget.bookTitle}" (página ${widget.currentPage}).',
          curatorName: curatorName,
          voiceTone: voiceTone,
          snippets: snippets,
          totalIndexedBooks: 1,
        ),
      );

      if (!mounted) return;
      setState(() {
        _curatorReply = reply;
        _citations = hits
            .map((h) => (pageNumber: h.pageNumber, chapter: h.chapterTitle))
            .toList(growable: false);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _curatorError = 'Falha ao consultar o Curador: $e');
    } finally {
      if (mounted) setState(() => _loadingCurator = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    color: AppPalettes.ribbonRed,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Dicionário Offline & Curador',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _termController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Digite ou edite uma palavra/conceito...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'Consultar dicionário offline',
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () => _refreshLookup(_termController.text),
                  ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: _refreshLookup,
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        key: const ValueKey('dict-domain-all'),
                        label: const Text('Todos'),
                        selected: _selectedDomain == null,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => _selectDomain(null),
                      ),
                    ),
                    for (final domain in _domainChipOrder)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          key: ValueKey('dict-domain-${domain.name}'),
                          label: Text(domain.shortLabel),
                          selected: _selectedDomain == domain,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => _selectDomain(
                            _selectedDomain == domain ? null : domain,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (_entry.headword.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppPalettes.warmWoodLight.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _entry.headword,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (_entry.isFound)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppPalettes.ribbonRed
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _entry.domain.label,
                                key: const ValueKey('dict-primary-domain'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppPalettes.ribbonRed,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          Text(
                            _entry.partOfSpeech,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      if (_entry.etymology != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _entry.etymology!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: AppPalettes.inkPrimary.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        _entry.definition,
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (_entry.example != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Ex.: "${_entry.example!}"',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppPalettes.inkPrimary.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                      if (_entry.secondarySenses.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Divider(height: 1),
                        const SizedBox(height: 6),
                        Text(
                          'Outros domínios:',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (final sec in _entry.secondarySenses)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• [${sec.domain.label}] (${sec.partOfSpeech}) ${sec.definition}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                      ],
                      if (!_entry.isFound && _entry.suggestions.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Sugestões próximas:',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final sug in _entry.suggestions)
                              ActionChip(
                                key: ValueKey('dict-suggestion-$sug'),
                                label: Text(sug),
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  _termController.text = sug;
                                  _refreshLookup(sug);
                                },
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      _loadingCurator ? null : () => unawaited(_askCurator()),
                  icon: _loadingCurator
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: const Text('Perguntar ao Curador'),
                ),
              ),
              if (_curatorError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _curatorError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              if (_curatorReply != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppPalettes.ribbonRed.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Curador (${_curatorReply!.appliedTone.label})',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppPalettes.ribbonRed,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _curatorReply!.message,
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (_citations.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final cit in _citations)
                              ActionChip(
                                avatar: const Icon(
                                  Icons.bookmark_outline,
                                  size: 16,
                                ),
                                label: Text(
                                  cit.chapter != null
                                      ? 'p. ${cit.pageNumber} · ${cit.chapter}'
                                      : 'p. ${cit.pageNumber}',
                                ),
                                onPressed: widget.onJumpToPage == null
                                    ? null
                                    : () {
                                        Navigator.of(context).pop();
                                        widget.onJumpToPage!(cit.pageNumber);
                                      },
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

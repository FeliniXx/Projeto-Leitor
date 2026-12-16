import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../app/theme/reading_themes.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../ai_indexing/domain/llm_client.dart';
import '../domain/curator_avatar_config.dart';
import '../domain/hybrid_search_engine.dart';
import 'curator_customization_screen.dart';
import 'widgets/curator_avatar_widget.dart';

/// Hybrid semantic + lexical search screen led by the animated Curator ("Clippy").
class CuratorSearchScreen extends ConsumerStatefulWidget {
  const CuratorSearchScreen({
    super.key,
    this.onOpenBookPage,
    this.initialQuery,
  });

  /// Callback invoked when the user taps a search hit to jump directly to [pageNumber].
  final Future<void> Function(BookWithProgress item, int pageNumber)?
      onOpenBookPage;
  final String? initialQuery;

  @override
  ConsumerState<CuratorSearchScreen> createState() =>
      _CuratorSearchScreenState();
}

class _CuratorSearchScreenState extends ConsumerState<CuratorSearchScreen> {
  final TextEditingController _queryController = TextEditingController();
  Timer? _debounce;
  int _searchGeneration = 0;

  bool _isSearching = false;
  List<SearchHit> _hits = const [];
  CuratorReply? _reply;
  CuratorExpression _expression = CuratorExpression.idle;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery?.trim() ?? '';
    if (initial.isNotEmpty) {
      _queryController.text = initial;
      unawaited(_executeHybridSearch(initial));
    } else {
      unawaited(_refreshCuratorReply(query: '', hits: const []));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String raw) {
    _debounce?.cancel();
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      _searchGeneration++;
      setState(() {
        _isSearching = false;
        _hits = const [];
        _expression = CuratorExpression.idle;
      });
      unawaited(_refreshCuratorReply(query: '', hits: const []));
      return;
    }

    setState(() => _expression = CuratorExpression.listening);
    _debounce = Timer(const Duration(milliseconds: 300), () {
      unawaited(_executeHybridSearch(trimmed));
    });
  }

  Future<void> _executeHybridSearch(String query) async {
    final generation = ++_searchGeneration;
    if (mounted) {
      setState(() {
        _isSearching = true;
        _expression = CuratorExpression.thinking;
      });
    }

    try {
      final hits = await ref.read(hybridSearchEngineProvider).search(query);
      if (!mounted || generation != _searchGeneration) return;

      await _refreshCuratorReply(query: query, hits: hits, gen: generation);
      if (!mounted || generation != _searchGeneration) return;

      setState(() {
        _hits = hits;
        _isSearching = false;
        _expression =
            hits.isEmpty ? CuratorExpression.emptyHint : CuratorExpression.happy;
      });
    } catch (_) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _isSearching = false;
        _expression = CuratorExpression.emptyHint;
      });
    }
  }

  Future<void> _refreshCuratorReply({
    required String query,
    required List<SearchHit> hits,
    int? gen,
  }) async {
    final profile = await ref.read(curatorDaoProvider).getProfile();
    final curatorName = profile?.name ?? 'Curador';
    final voiceTone =
        CuratorVoiceTone.fromStorage(profile?.voiceTone ?? 'friendly');

    final reply = await ref.read(llmClientProvider).askCurator(
          CuratorPromptRequest(
            query: query,
            curatorName: curatorName,
            voiceTone: voiceTone,
            snippets: hits
                .take(4)
                .map(
                  (h) => CuratorSnippetContext(
                    bookTitle: h.bookTitle,
                    pageNumber: h.pageNumber,
                    chapterTitle: h.chapterTitle,
                    snippet: h.snippet,
                  ),
                )
                .toList(growable: false),
          ),
        );

    if (!mounted) return;
    if (gen != null && gen != _searchGeneration) return;
    setState(() => _reply = reply);
  }

  Future<void> _openHitInReader(SearchHit hit) async {
    final books =
        await ref.read(booksDaoProvider).watchFilteredBooks(const BookFilter()).first;
    final match = books.where((b) => b.book.id == hit.bookId);
    if (!mounted || match.isEmpty) return;
    await widget.onOpenBookPage?.call(match.first, hit.pageNumber);
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(curatorProfileProvider);
    final profile = profileAsync.value;
    final avatarConfig = profile != null
        ? CuratorAvatarConfig.fromJsonString(profile.avatarConfigJson)
        : const CuratorAvatarConfig();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Busca Semântica & Curador'),
        actions: [
          IconButton(
            tooltip: 'Personalizar Curador',
            icon: const Icon(Icons.face_retouching_natural),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CuratorCustomizationScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _queryController,
              onChanged: _onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText:
                    'Pesquise por ideias, conceitos ou palavras nos seus PDFs…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _queryController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _queryController.clear();
                          _onQueryChanged('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          // Animated Curator speech bubble
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppPalettes.warmWoodLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CuratorAvatarWidget(
                    config: avatarConfig,
                    expression: _expression,
                    size: 74,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              profile?.name ?? 'Curador',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 8),
                            if (_reply != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _reply!.appliedTone.label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _reply?.message ?? 'Analisando biblioteca offline…',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (_reply != null &&
                            _reply!.suggestedFollowUps.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final chip in _reply!.suggestedFollowUps)
                                ActionChip(
                                  label: Text(
                                    chip,
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    _queryController.text = chip;
                                    _onQueryChanged(chip);
                                  },
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isSearching) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _hits.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _queryController.text.trim().isEmpty
                            ? 'Digite acima para buscar trechos com FTS5 + Embeddings (RRF).'
                            : 'Nenhum trecho correspondente encontrado.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppPalettes.inkPrimary.withValues(alpha: 0.7),
                            ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: _hits.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final hit = _hits[index];
                      final matchTag = hit.isHybridMatch
                          ? 'Híbrido (RRF)'
                          : (hit.bm25Rank != null ? 'Exato (BM25)' : 'Semântico');

                      return Card(
                        child: ListTile(
                          onTap: () => unawaited(_openHitInReader(hit)),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  hit.bookTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Chip(
                                label: Text(
                                  'p. ${hit.pageNumber}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (hit.chapterTitle != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    hit.chapterTitle!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(color: AppPalettes.ribbonRed),
                                  ),
                                ),
                              Text(
                                hit.snippet,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$matchTag • RRF ${hit.rrfScore.toStringAsFixed(4)}'
                                '${hit.cosineScore != null ? ' • cos ${hit.cosineScore!.toStringAsFixed(2)}' : ''}',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

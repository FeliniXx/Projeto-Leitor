import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/tables/tables.dart';
import '../../../curator_search/domain/hybrid_search_engine.dart';
import 'confirm_removal_dialog.dart';
import 'reader_annotations_tab.dart';

/// Reader sheet with in-book search, the table of contents, bookmarks and
/// annotations.
///
/// Kept free of `package:pdfrx` imports so VM widget tests run cleanly.
class ReaderNavigationSheet extends StatefulWidget {
  const ReaderNavigationSheet({
    super.key,
    required this.bookId,
    required this.toc,
    required this.onSelectBookmarkPage,
    required this.onSelectAnnotationPage,
    this.onSearch,
    this.onSelectSearchPage,
    this.searchNotice,
  });

  final String bookId;
  final Widget toc;
  final ValueChanged<int> onSelectBookmarkPage;
  final ValueChanged<int> onSelectAnnotationPage;

  /// Searches this book's text; the search field is hidden when `null`.
  final Future<List<SearchHit>> Function(String query)? onSearch;
  final ValueChanged<int>? onSelectSearchPage;

  /// Why the search may find nothing yet (text not extracted), if so.
  final String? searchNotice;

  /// Explains a book whose text cannot be searched yet, from its
  /// `indexingStatus` storage value.
  static String? searchNoticeFor(String indexingStatus) {
    return switch (IndexingStatus.fromStorage(indexingStatus)) {
      IndexingStatus.localDone || IndexingStatus.aiDone => null,
      IndexingStatus.needsOcr =>
        'Este PDF é escaneado. Rode o OCR no menu do livro para buscar no texto.',
      IndexingStatus.error =>
        'Não foi possível ler o texto deste PDF.',
      IndexingStatus.pending => 'O texto deste livro ainda está sendo preparado.',
    };
  }

  @override
  State<ReaderNavigationSheet> createState() => _ReaderNavigationSheetState();
}

class _ReaderNavigationSheetState extends State<ReaderNavigationSheet> {
  final _query = TextEditingController();
  Timer? _debounce;
  int _generation = 0;
  List<SearchHit> _hits = const [];
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onQueryChanged(String text) {
    _debounce?.cancel();
    final generation = ++_generation;
    if (text.trim().isEmpty) {
      setState(() {
        _hits = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      List<SearchHit> hits;
      try {
        hits = await widget.onSearch!(text);
      } catch (_) {
        hits = const [];
      }
      if (!mounted || generation != _generation) return;
      setState(() {
        _hits = hits;
        _searching = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = _query.text.trim().isNotEmpty;
    return DefaultTabController(
      length: 3,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              if (widget.onSearch != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    key: const ValueKey('reader-search-field'),
                    controller: _query,
                    onChanged: _onQueryChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Buscar neste livro',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: isSearching
                          ? IconButton(
                              tooltip: 'Limpar busca',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _query.clear();
                                _onQueryChanged('');
                              },
                            )
                          : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              if (isSearching)
                Expanded(child: _buildResults(context))
              else ...[
                const TabBar(
                  // Three labels must fit on narrow phones with enlarged text.
                  labelPadding: EdgeInsets.symmetric(horizontal: 4),
                  tabs: [
                    Tab(text: 'Sumário'),
                    Tab(text: 'Marcadores'),
                    Tab(text: 'Anotações'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      widget.toc,
                      _BookmarksTab(
                        bookId: widget.bookId,
                        onSelectPage: widget.onSelectBookmarkPage,
                      ),
                      ReaderAnnotationsTab(
                        bookId: widget.bookId,
                        onSelectPage: widget.onSelectAnnotationPage,
                      ),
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

  Widget _buildResults(BuildContext context) {
    if (_searching) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_hits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            widget.searchNotice ?? 'Nada encontrado neste livro.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: _hits.length,
      itemBuilder: (context, index) {
        final hit = _hits[index];
        final chapter = hit.chapterTitle?.trim() ?? '';
        return ListTile(
          key: ValueKey('search-hit-${hit.chunkId}'),
          title: Text(
            hit.snippet.trim(),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            chapter.isEmpty
                ? 'p. ${hit.pageNumber}'
                : 'p. ${hit.pageNumber} · $chapter',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () {
            Navigator.of(context).pop();
            widget.onSelectSearchPage?.call(hit.pageNumber);
          },
        );
      },
    );
  }
}

class _BookmarksTab extends ConsumerWidget {
  const _BookmarksTab({required this.bookId, required this.onSelectPage});

  final String bookId;
  final ValueChanged<int> onSelectPage;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Bookmark bookmark,
  ) async {
    final dao = ref.read(bookmarksDaoProvider);
    final result = await showDialog<({String label, String note})>(
      context: context,
      builder: (_) => _BookmarkEditDialog(bookmark: bookmark),
    );
    if (result == null) return;
    await dao.renameBookmark(
      bookmark.id,
      label: result.label.isEmpty
          ? 'Página ${bookmark.pageNumber}'
          : result.label,
      note: result.note,
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    Bookmark bookmark,
  ) async {
    final dao = ref.read(bookmarksDaoProvider);
    final confirmed = await confirmRemoval(
      context,
      title: 'Remover marcador?',
      description: '"${bookmark.label}", página ${bookmark.pageNumber}.',
    );
    if (confirmed) await dao.softDeleteBookmark(bookmark.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(bookBookmarksProvider(bookId)).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Erro ao carregar marcadores: $error'),
            ),
          ),
          data: (bookmarks) {
            if (bookmarks.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Nenhum marcador neste livro.\nToque no ícone de marcador, ao lado do número da página, para marcar onde você está.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: EdgeInsets.only(
                top: 8,
                bottom: 8 + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: bookmarks.length,
              itemBuilder: (context, index) {
                final bookmark = bookmarks[index];
                final note = bookmark.note?.trim() ?? '';
                return ListTile(
                  key: ValueKey('bookmark-${bookmark.id}'),
                  leading: const Icon(
                    Icons.bookmark_rounded,
                    color: AppPalettes.ribbonRed,
                  ),
                  title: Text(
                    bookmark.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    note.isEmpty
                        ? 'p. ${bookmark.pageNumber}'
                        : 'p. ${bookmark.pageNumber} · $note',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<VoidCallback>(
                    tooltip: 'Opções do marcador',
                    onSelected: (action) => action(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: () => unawaited(_edit(context, ref, bookmark)),
                        child: const Text('Editar nome e nota'),
                      ),
                      PopupMenuItem(
                        value: () => unawaited(_remove(context, ref, bookmark)),
                        child: const Text('Remover'),
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelectPage(bookmark.pageNumber);
                  },
                );
              },
            );
          },
        );
  }
}

class _BookmarkEditDialog extends StatefulWidget {
  const _BookmarkEditDialog({required this.bookmark});

  final Bookmark bookmark;

  @override
  State<_BookmarkEditDialog> createState() => _BookmarkEditDialogState();
}

class _BookmarkEditDialogState extends State<_BookmarkEditDialog> {
  late final _label = TextEditingController(text: widget.bookmark.label);
  late final _note = TextEditingController(text: widget.bookmark.note ?? '');

  @override
  void dispose() {
    _label.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Marcador da página ${widget.bookmark.pageNumber}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('bookmark-label-field'),
              controller: _label,
              decoration: const InputDecoration(labelText: 'Nome'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('bookmark-note-field'),
              controller: _note,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Nota (opcional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            (label: _label.text.trim(), note: _note.text.trim()),
          ),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

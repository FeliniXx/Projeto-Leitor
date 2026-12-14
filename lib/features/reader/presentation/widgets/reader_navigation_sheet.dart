import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/app_database.dart';
import 'confirm_removal_dialog.dart';
import 'reader_annotations_tab.dart';

/// Reader sheet with the table of contents, bookmarks and annotations.
///
/// Kept free of `package:pdfrx` imports so VM widget tests run cleanly.
class ReaderNavigationSheet extends StatelessWidget {
  const ReaderNavigationSheet({
    super.key,
    required this.bookId,
    required this.toc,
    required this.onSelectBookmarkPage,
    required this.onSelectAnnotationPage,
  });

  final String bookId;
  final Widget toc;
  final ValueChanged<int> onSelectBookmarkPage;
  final ValueChanged<int> onSelectAnnotationPage;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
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
                  toc,
                  _BookmarksTab(
                    bookId: bookId,
                    onSelectPage: onSelectBookmarkPage,
                  ),
                  ReaderAnnotationsTab(
                    bookId: bookId,
                    onSelectPage: onSelectAnnotationPage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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

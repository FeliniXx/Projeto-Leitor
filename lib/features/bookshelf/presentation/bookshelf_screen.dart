import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../curator_search/presentation/curator_customization_screen.dart';
import '../../curator_search/presentation/curator_search_screen.dart';
import '../../focus_mode/presentation/focus_session_sheet.dart';
import '../../reader/presentation/book_reader_screen.dart';
import '../../reader/presentation/split_book_reader_screen.dart';
import '../../sync/presentation/cloud_sync_screen.dart';
import 'library_home_view.dart';

/// Top-level app home wiring PDFium (`BookReaderScreen` / `importBookServiceProvider`)
/// into the `pdfrx`-free spatial [LibraryHomeView].
class BookshelfScreen extends ConsumerStatefulWidget {
  const BookshelfScreen({super.key});

  @override
  ConsumerState<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends ConsumerState<BookshelfScreen> {
  bool _isImporting = false;

  Future<void> _pickAndImportPdf() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);

    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      final path = picked?.path;
      if (path == null) return;

      final outcome =
          await ref.read(importBookServiceProvider).importLocalPdf(File(path));

      if (!mounted) return;
      final String message;
      if (outcome.wasReconnected) {
        message =
            'PDF reconectado! Progresso, marcadores e anotações restaurados.';
      } else if (outcome.wasDuplicate) {
        message = 'Este livro já está na sua estante.';
      } else {
        message = 'Livro importado para a estante offline.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao importar PDF: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  Future<void> _offloadBook(BookWithProgress item) async {
    await ref.read(importBookServiceProvider).offloadLocalPdf(item.book.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'PDF local removido para liberar espaço. Progresso e anotações preservados.',
        ),
      ),
    );
  }

  List<BookWithProgress> _collectDownloadedBooks() {
    final groups = ref.read(bookshelfGroupsProvider).asData?.value ?? const [];
    final seenIds = <String>{};
    final result = <BookWithProgress>[];
    for (final group in groups) {
      for (final item in group.books) {
        if (item.book.isDownloaded && seenIds.add(item.book.id)) {
          result.add(item);
        }
      }
    }
    return result;
  }

  Future<void> _openSplitScreen({BookWithProgress? primary}) async {
    final downloaded = _collectDownloadedBooks();
    if (downloaded.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Importe ao menos um PDF para abrir em Tela Dividida.',
          ),
        ),
      );
      return;
    }

    final resolvedPrimary = primary ?? downloaded.first;
    final secondary = await showModalBottomSheet<BookWithProgress>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Escolher segundo livro (Tela Dividida)',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: downloaded.length,
                itemBuilder: (_, index) {
                  final candidate = downloaded[index];
                  final isSame = candidate.book.id == resolvedPrimary.book.id;
                  return ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(
                      candidate.book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      isSame
                          ? 'Mesmo livro (comparar capítulos lado a lado)'
                          : (candidate.book.author ?? 'PDF offline'),
                    ),
                    onTap: () => Navigator.of(ctx).pop(candidate),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (secondary == null || !mounted) return;
    ref.read(splitReaderSessionProvider.notifier)
      ..openPrimary(resolvedPrimary)
      ..openSecondary(secondary);

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SplitBookReaderScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LibraryHomeView(
      isImporting: _isImporting,
      onImportPdf: _pickAndImportPdf,
      onOpenSplitWorkspace: () => unawaited(_openSplitScreen()),
      onOpenBookInSplit: (item) => unawaited(_openSplitScreen(primary: item)),
      onOffloadBook: _offloadBook,
      onOpenBook: (item) {
        unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BookReaderScreen(item: item),
            ),
          ),
        );
      },
      onOpenSemanticSearch: (initialQuery) {
        unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CuratorSearchScreen(
                initialQuery: initialQuery,
                onOpenBookPage: (item, pageNumber) =>
                    Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BookReaderScreen(
                      item: item,
                      initialPage: pageNumber,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      onOpenFocusMode: () {
        unawaited(
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (_) => const FocusSessionSheet(),
          ),
        );
      },
      onOpenCloudSync: () {
        unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CloudSyncScreen(),
            ),
          ),
        );
      },
      onOpenCuratorCustomization: () {
        unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CuratorCustomizationScreen(),
            ),
          ),
        );
      },
    );
  }
}

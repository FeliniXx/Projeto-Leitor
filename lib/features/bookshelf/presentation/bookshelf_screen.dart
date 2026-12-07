import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../curator_search/presentation/curator_customization_screen.dart';
import '../../curator_search/presentation/curator_search_screen.dart';
import '../../focus_mode/presentation/focus_session_sheet.dart';
import '../../reader/presentation/book_reader_screen.dart';
import '../../sync/presentation/cloud_sync_screen.dart';
import 'widgets/book_block_card.dart';
import 'widgets/library_filter_bar.dart';
import 'widgets/wood_shelf_surface.dart';

/// Primary Virtual Bookshelf screen with shelf blocks, combined filters, and local import.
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

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(bookshelfGroupsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estante Inteligente'),
        actions: [
          IconButton(
            tooltip: 'Busca Semântica & Curador',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CuratorSearchScreen(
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
              );
            },
          ),
          IconButton(
            tooltip: 'Modo Foco (Pomodoro)',
            icon: const Icon(Icons.timer_outlined),
            onPressed: () {
              unawaited(
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const FocusSessionSheet(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Sincronização em Nuvem',
            icon: const Icon(Icons.cloud_sync_outlined),
            onPressed: () {
              unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CloudSyncScreen(),
                  ),
                ),
              );
            },
          ),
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
      body: WoodShelfBackground(
        child: Column(
          children: [
            const LibraryFilterBar(),
            Expanded(
              child: groupsAsync.when(
                data: (groups) {
                  if (groups.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Nenhum livro encontrado.\nImporte um PDF ou ajuste os filtros acima.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    itemCount: groups.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 22),
                    itemBuilder: (context, index) {
                      return BookBlockCard(
                        group: groups[index],
                        onBookTap: (item) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BookReaderScreen(item: item),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (err, _) =>
                    Center(child: Text('Erro ao carregar estante: $err')),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isImporting ? null : _pickAndImportPdf,
        icon: _isImporting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
        label: const Text('Importar PDF'),
      ),
    );
  }
}

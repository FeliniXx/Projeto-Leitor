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

  @override
  Widget build(BuildContext context) {
    return LibraryHomeView(
      isImporting: _isImporting,
      onImportPdf: _pickAndImportPdf,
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

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/annotations_dao.dart';
import '../../../annotations/domain/ink_stroke.dart';
import 'confirm_removal_dialog.dart';

/// Lists every highlight, sticky note and handwritten page of one book.
class ReaderAnnotationsTab extends ConsumerWidget {
  const ReaderAnnotationsTab({
    super.key,
    required this.bookId,
    required this.onSelectPage,
  });

  final String bookId;
  final ValueChanged<int> onSelectPage;

  Future<void> _editNote(
    BuildContext context,
    AnnotationsDao dao,
    StickyNote note,
  ) async {
    final content = await showDialog<String>(
      context: context,
      builder: (_) => _StickyNoteEditDialog(note: note),
    );
    if (content != null) await dao.updateStickyNoteContent(note.id, content);
  }

  List<_AnnotationEntry> _entries(
    BuildContext context,
    AnnotationsDao dao, {
    required List<Annotation> highlights,
    required List<StickyNote> notes,
    required List<InkPageSummary> inkPages,
  }) {
    Future<void> remove(
      String title,
      String description,
      Future<void> Function() action,
    ) async {
      if (await confirmRemoval(
        context,
        title: title,
        description: description,
      )) {
        await action();
      }
    }

    final entries = [
      for (final highlight in highlights)
        _AnnotationEntry(
          id: highlight.id,
          pageNumber: highlight.pageNumber,
          createdAt: highlight.createdAt,
          icon: Icons.border_color_rounded,
          color: parseAnnotationHexColor(highlight.colorHex),
          title: _orElse(highlight.extractedText, 'Destaque sem texto'),
          onRemove: () => remove(
            'Remover destaque?',
            _orElse(
              highlight.extractedText,
              'Destaque da página ${highlight.pageNumber}.',
            ),
            () => dao.softDeleteAnnotation(highlight.id),
          ),
        ),
      for (final note in notes)
        _AnnotationEntry(
          id: note.id,
          pageNumber: note.pageNumber,
          createdAt: note.createdAt,
          icon: Icons.sticky_note_2_rounded,
          color: parseAnnotationHexColor(note.colorHex),
          title: _orElse(note.content, 'Post-it vazio'),
          onEdit: () => _editNote(context, dao, note),
          onRemove: () => remove(
            'Remover post-it?',
            _orElse(note.content, 'Post-it da página ${note.pageNumber}.'),
            () => dao.softDeleteStickyNote(note.id),
          ),
        ),
      for (final ink in inkPages)
        _AnnotationEntry(
          id: 'ink-${ink.pageNumber}',
          pageNumber: ink.pageNumber,
          createdAt: ink.createdAt,
          icon: Icons.draw_rounded,
          color: const Color(0xFFE2E8F0),
          title: 'Escrita à mão',
          detail: _strokes(ink.strokeCount),
          onRemove: () => remove(
            'Remover escrita à mão?',
            'Isso apaga o que foi escrito na página ${ink.pageNumber} (${_strokes(ink.strokeCount)}).',
            () => dao.softDeleteInkOnPage(bookId, ink.pageNumber),
          ),
        ),
    ];
    return entries
      ..sort((a, b) {
        final byPage = a.pageNumber.compareTo(b.pageNumber);
        return byPage != 0 ? byPage : a.createdAt.compareTo(b.createdAt);
      });
  }

  static String _strokes(int count) => count == 1 ? '1 traço' : '$count traços';

  static String _orElse(String? text, String fallback) {
    final trimmed = text?.trim() ?? '';
    return trimmed.isEmpty ? fallback : trimmed;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highlights = ref.watch(bookHighlightsProvider(bookId));
    final notes = ref.watch(bookStickyNotesProvider(bookId));
    final inkPages = ref.watch(bookInkPagesProvider(bookId));

    final error = highlights.error ?? notes.error ?? inkPages.error;
    if (error != null) {
      return _Message('Erro ao carregar anotações: $error');
    }
    if (!highlights.hasValue || !notes.hasValue || !inkPages.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }

    final entries = _entries(
      context,
      ref.read(annotationsDaoProvider),
      highlights: highlights.requireValue,
      notes: notes.requireValue,
      inkPages: inkPages.requireValue,
    );
    if (entries.isEmpty) {
      return const _Message(
        'Nenhuma anotação neste livro.\nDestaques, post-its e o que você escrever à mão aparecem aqui.',
      );
    }

    return ListView.builder(
      padding: EdgeInsets.only(
        top: 8,
        bottom: 8 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final detail = entry.detail;
        final onEdit = entry.onEdit;
        return ListTile(
          key: ValueKey('annotation-${entry.id}'),
          leading: DecoratedBox(
            decoration: BoxDecoration(
              color: entry.color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(entry.icon, size: 18, color: const Color(0xFF2B2100)),
            ),
          ),
          title: Text(
            entry.title,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            detail == null
                ? 'p. ${entry.pageNumber}'
                : 'p. ${entry.pageNumber} · $detail',
          ),
          trailing: PopupMenuButton<VoidCallback>(
            tooltip: 'Opções da anotação',
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              if (onEdit != null)
                PopupMenuItem(
                  value: () => unawaited(onEdit()),
                  child: const Text('Editar texto'),
                ),
              PopupMenuItem(
                value: () => unawaited(entry.onRemove()),
                child: const Text('Remover'),
              ),
            ],
          ),
          onTap: () {
            Navigator.of(context).pop();
            onSelectPage(entry.pageNumber);
          },
        );
      },
    );
  }
}

class _AnnotationEntry {
  const _AnnotationEntry({
    required this.id,
    required this.pageNumber,
    required this.createdAt,
    required this.icon,
    required this.color,
    required this.title,
    required this.onRemove,
    this.detail,
    this.onEdit,
  });

  final String id;
  final int pageNumber;
  final int createdAt;
  final IconData icon;
  final Color color;
  final String title;
  final String? detail;
  final Future<void> Function()? onEdit;
  final Future<void> Function() onRemove;
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}

class _StickyNoteEditDialog extends StatefulWidget {
  const _StickyNoteEditDialog({required this.note});

  final StickyNote note;

  @override
  State<_StickyNoteEditDialog> createState() => _StickyNoteEditDialogState();
}

class _StickyNoteEditDialogState extends State<_StickyNoteEditDialog> {
  late final _content = TextEditingController(text: widget.note.content);

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Post-it da página ${widget.note.pageNumber}'),
      content: SingleChildScrollView(
        child: TextField(
          key: const ValueKey('sticky-note-field'),
          controller: _content,
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          decoration: const InputDecoration(labelText: 'Texto'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_content.text.trim()),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

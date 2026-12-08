import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../domain/ink_stroke.dart';

/// Displays normalized `[relX, relY]` digital sticky notes anchored directly
/// inside the PDF page's `AspectRatio` coordinate space so notes remain aligned
/// across any zoom scale or device orientation.
class StickyNoteOverlay extends StatefulWidget {
  const StickyNoteOverlay({
    super.key,
    required this.notes,
    required this.onUpdateContent,
    required this.onUpdatePosition,
    required this.onDeleteNote,
    this.initiallyExpandedNoteId,
  });

  final List<StickyNote> notes;
  final Future<void> Function(String noteId, String content) onUpdateContent;
  final Future<void> Function(String noteId, double relX, double relY)
      onUpdatePosition;
  final Future<void> Function(String noteId) onDeleteNote;
  final String? initiallyExpandedNoteId;

  @override
  State<StickyNoteOverlay> createState() => _StickyNoteOverlayState();
}

class _StickyNoteOverlayState extends State<StickyNoteOverlay> {
  String? _expandedNoteId;
  final Map<String, Offset> _dragOverrides = {};

  @override
  void initState() {
    super.initState();
    _expandedNoteId = widget.initiallyExpandedNoteId;
  }

  @override
  void didUpdateWidget(covariant StickyNoteOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initiallyExpandedNoteId != null &&
        widget.initiallyExpandedNoteId != oldWidget.initiallyExpandedNoteId) {
      _expandedNoteId = widget.initiallyExpandedNoteId;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        if (width <= 0 || height <= 0) return const SizedBox.shrink();

        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final note in widget.notes) _buildNoteItem(note, width, height),
          ],
        );
      },
    );
  }

  Widget _buildNoteItem(StickyNote note, double width, double height) {
    final override = _dragOverrides[note.id];
    final relX = (override?.dx ?? note.relX).clamp(0.0, 1.0);
    final relY = (override?.dy ?? note.relY).clamp(0.0, 1.0);
    final isExpanded = _expandedNoteId == note.id;

    final leftPx = (relX * width).clamp(0.0, (width - (isExpanded ? 210 : 32)).clamp(0.0, width));
    final topPx = (relY * height).clamp(0.0, (height - (isExpanded ? 150 : 32)).clamp(0.0, height));
    final noteColor =
        parseAnnotationHexColor(note.colorHex, fallback: const Color(0xFFFFF3A8));

    return Positioned(
      left: leftPx,
      top: topPx,
      child: GestureDetector(
        onPanUpdate: (details) {
          final current = _dragOverrides[note.id] ?? Offset(note.relX, note.relY);
          final next = Offset(
            (current.dx + details.delta.dx / width).clamp(0.0, 1.0),
            (current.dy + details.delta.dy / height).clamp(0.0, 1.0),
          );
          setState(() => _dragOverrides[note.id] = next);
        },
        onPanEnd: (_) {
          final committed = _dragOverrides.remove(note.id);
          if (committed != null) {
            widget.onUpdatePosition(note.id, committed.dx, committed.dy);
          }
        },
        child: isExpanded
            ? _ExpandedStickyCard(
                note: note,
                color: noteColor,
                onCollapse: () => setState(() => _expandedNoteId = null),
                onSave: (text) async {
                  await widget.onUpdateContent(note.id, text);
                  if (mounted) setState(() => _expandedNoteId = null);
                },
                onDelete: () async {
                  await widget.onDeleteNote(note.id);
                  if (mounted && _expandedNoteId == note.id) {
                    setState(() => _expandedNoteId = null);
                  }
                },
              )
            : Tooltip(
                message: note.content.isEmpty ? 'Post-it vazio' : note.content,
                child: InkWell(
                  key: ValueKey('sticky-pin-${note.id}'),
                  onTap: () => setState(() => _expandedNoteId = note.id),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: noteColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF9C7A1C),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(1, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.sticky_note_2_rounded,
                      size: 18,
                      color: Color(0xFF4A3800),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _ExpandedStickyCard extends StatefulWidget {
  const _ExpandedStickyCard({
    required this.note,
    required this.color,
    required this.onCollapse,
    required this.onSave,
    required this.onDelete,
  });

  final StickyNote note;
  final Color color;
  final VoidCallback onCollapse;
  final Future<void> Function(String text) onSave;
  final Future<void> Function() onDelete;

  @override
  State<_ExpandedStickyCard> createState() => _ExpandedStickyCardState();
}

class _ExpandedStickyCardState extends State<_ExpandedStickyCard> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.note.content);
  }

  @override
  void didUpdateWidget(covariant _ExpandedStickyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note.id != widget.note.id) {
      _controller.text = widget.note.content;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      key: ValueKey('sticky-card-${widget.note.id}'),
      elevation: 6,
      borderRadius: BorderRadius.circular(10),
      color: widget.color,
      child: Container(
        width: 210,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFB38E24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.drag_indicator,
                  size: 16,
                  color: Color(0xFF5A4500),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'Nota',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4A3800),
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey('sticky-delete-${widget.note.id}'),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  tooltip: 'Excluir post-it',
                  onPressed: widget.onDelete,
                  icon: const Icon(Icons.delete_outline, size: 17),
                  color: const Color(0xFF7D2424),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  tooltip: 'Recolher',
                  onPressed: widget.onCollapse,
                  icon: const Icon(Icons.close, size: 17),
                  color: const Color(0xFF4A3800),
                ),
              ],
            ),
            TextField(
              controller: _controller,
              maxLines: 3,
              minLines: 2,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF2B2100)),
              decoration: const InputDecoration(
                hintText: 'Escreva uma anotação...',
                isDense: true,
                border: InputBorder.none,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => widget.onSave(_controller.text.trim()),
                child: const Text(
                  'Salvar',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF5A3E00),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

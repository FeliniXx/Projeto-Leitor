import 'package:material_ui/material_ui.dart';

import '../../domain/reception_scene.dart';
import 'bookend_art.dart';

/// What the reader can change on a shelf of the hall: its name and the
/// bookends holding its books.
class ShelfMenuSheet extends StatelessWidget {
  const ShelfMenuSheet({
    super.key,
    required this.shelfName,
    required this.bookend,
    required this.onRename,
    required this.onBookend,
  });

  final String shelfName;
  final BookendStyle bookend;
  final VoidCallback onRename;
  final ValueChanged<BookendStyle> onBookend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(shelfName, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            ListTile(
              key: const ValueKey('shelf-menu-rename'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Renomear'),
              onTap: onRename,
            ),
            Text('Apoio de livros', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final style in BookendStyle.values)
                  Expanded(
                    child: _BookendChoice(
                      style: style,
                      selected: style == bookend,
                      onTap: () => onBookend(style),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BookendChoice extends StatelessWidget {
  const _BookendChoice({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final BookendStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        key: ValueKey('shelf-menu-bookend-${style.name}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
          decoration: BoxDecoration(
            color: const Color(0xFF3A2616),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? scheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 64,
                child: AspectRatio(
                  aspectRatio: 0.55,
                  child: BookendArt(style: style, booksOnRight: true),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                style.label,
                style: const TextStyle(color: Color(0xFFF2E6D0), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

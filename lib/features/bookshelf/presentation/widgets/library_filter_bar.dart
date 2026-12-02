import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/daos/books_dao.dart';
import '../../../../core/database/tables/tables.dart';

enum DateFilterPreset {
  all('Qualquer data'),
  last7Days('Últimos 7 dias'),
  last30Days('Últimos 30 dias'),
  olderThan30Days('Mais de 30 dias');

  const DateFilterPreset(this.label);
  final String label;

  ({DateTime? after, DateTime? before}) toDateRange(DateTime now) {
    switch (this) {
      case DateFilterPreset.all:
        return (after: null, before: null);
      case DateFilterPreset.last7Days:
        return (after: now.subtract(const Duration(days: 7)), before: null);
      case DateFilterPreset.last30Days:
        return (after: now.subtract(const Duration(days: 30)), before: null);
      case DateFilterPreset.olderThan30Days:
        return (after: null, before: now.subtract(const Duration(days: 30)));
    }
  }
}

/// Combined dropdown bar filtering by Author, Import Date, Reading Status, and Sort Order.
class LibraryFilterBar extends ConsumerWidget {
  const LibraryFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(bookFilterProvider);
    final datePreset = ref.watch(dateFilterPresetProvider);
    final authorsAsync = ref.watch(distinctAuthorsProvider);
    final authors = authorsAsync.asData?.value ?? const <String>[];

    final hasActiveFilter = filter.author != null ||
        filter.status != null ||
        datePreset != DateFilterPreset.all;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppPalettes.warmWoodSurface.withValues(alpha: 0.9),
        border: Border(
          bottom: BorderSide(
            color: AppPalettes.shelfLedge.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _DropdownPill<String?>(
              label: 'Autor',
              value: authors.contains(filter.author) ? filter.author : null,
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todos os autores'),
                ),
                for (final author in authors)
                  DropdownMenuItem<String?>(
                    value: author,
                    child: Text(author, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                ref.read(bookFilterProvider.notifier).update(
                      filter.copyWith(
                        author: value,
                        clearAuthor: value == null,
                      ),
                    );
              },
            ),
            const SizedBox(width: 8),
            _DropdownPill<DateFilterPreset>(
              label: 'Data',
              value: datePreset,
              items: [
                for (final preset in DateFilterPreset.values)
                  DropdownMenuItem<DateFilterPreset>(
                    value: preset,
                    child: Text(preset.label),
                  ),
              ],
              onChanged: (preset) {
                if (preset == null) return;
                ref.read(dateFilterPresetProvider.notifier).setPreset(preset);
                final range = preset.toDateRange(DateTime.now());
                ref.read(bookFilterProvider.notifier).update(
                      BookFilter(
                        author: filter.author,
                        status: filter.status,
                        shelfId: filter.shelfId,
                        sortOrder: filter.sortOrder,
                        addedAfter: range.after,
                        addedBefore: range.before,
                      ),
                    );
              },
            ),
            const SizedBox(width: 8),
            _DropdownPill<ReadingStatus?>(
              label: 'Status',
              value: filter.status,
              items: const [
                DropdownMenuItem<ReadingStatus?>(
                  value: null,
                  child: Text('Todos os status'),
                ),
                DropdownMenuItem<ReadingStatus?>(
                  value: ReadingStatus.unread,
                  child: Text('Não lido'),
                ),
                DropdownMenuItem<ReadingStatus?>(
                  value: ReadingStatus.inProgress,
                  child: Text('Em andamento'),
                ),
                DropdownMenuItem<ReadingStatus?>(
                  value: ReadingStatus.completed,
                  child: Text('Concluído'),
                ),
              ],
              onChanged: (value) {
                ref.read(bookFilterProvider.notifier).update(
                      filter.copyWith(
                        status: value,
                        clearStatus: value == null,
                      ),
                    );
              },
            ),
            const SizedBox(width: 8),
            _DropdownPill<BooksSortOrder>(
              label: 'Ordem',
              value: filter.sortOrder,
              items: const [
                DropdownMenuItem(
                  value: BooksSortOrder.recentActivity,
                  child: Text('Lidos recentemente'),
                ),
                DropdownMenuItem(
                  value: BooksSortOrder.addedNewest,
                  child: Text('Importação recente'),
                ),
                DropdownMenuItem(
                  value: BooksSortOrder.titleAsc,
                  child: Text('Título (A–Z)'),
                ),
                DropdownMenuItem(
                  value: BooksSortOrder.authorAsc,
                  child: Text('Autor (A–Z)'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                ref.read(bookFilterProvider.notifier).update(
                      filter.copyWith(sortOrder: value),
                    );
              },
            ),
            if (hasActiveFilter) ...[
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.close, size: 16),
                label: const Text('Limpar'),
                onPressed: () {
                  ref
                      .read(dateFilterPresetProvider.notifier)
                      .setPreset(DateFilterPreset.all);
                  ref.read(bookFilterProvider.notifier).reset();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DropdownPill<T> extends StatelessWidget {
  const _DropdownPill({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppPalettes.warmWoodLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppPalettes.shelfLedge.withValues(alpha: 0.7),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppPalettes.inkPrimary,
                fontWeight: FontWeight.w500,
              ),
          icon: const Icon(Icons.keyboard_arrow_down, size: 18),
          items: items,
          onChanged: onChanged,
          hint: Text(label),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/daos/books_dao.dart';
import '../../../../core/database/tables/tables.dart';
import '../../domain/library_filter_state.dart';

/// Rich filter sheet triggered by the top-right shelf filter button.
///
/// Covers themes/shelves, authors, subjects/tags, keywords, series/volumes,
/// Favorites, To Read, reading status, import date, and sorting.
class LibraryFilterSheet extends ConsumerStatefulWidget {
  const LibraryFilterSheet({super.key});

  @override
  ConsumerState<LibraryFilterSheet> createState() => _LibraryFilterSheetState();
}

class _LibraryFilterSheetState extends ConsumerState<LibraryFilterSheet> {
  late BookFilter _draft;
  late DateFilterPreset _datePreset;
  late final TextEditingController _keywordController;

  @override
  void initState() {
    super.initState();
    _draft = ref.read(bookFilterProvider);
    _datePreset = ref.read(dateFilterPresetProvider);
    _keywordController = TextEditingController(text: _draft.keyword ?? '');
  }

  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }

  void _apply() {
    final kw = _keywordController.text.trim();
    final range = _datePreset.toDateRange(DateTime.now());
    final finalFilter = BookFilter(
      author: _draft.author,
      status: _draft.status,
      shelfId: _draft.shelfId,
      onlyFavorites: _draft.onlyFavorites,
      onlyToRead: _draft.onlyToRead,
      seriesName: _draft.seriesName,
      tag: _draft.tag,
      keyword: kw.isEmpty ? null : kw,
      sortOrder: _draft.sortOrder,
      addedAfter: range.after,
      addedBefore: range.before,
    );
    ref.read(dateFilterPresetProvider.notifier).setPreset(_datePreset);
    ref.read(bookFilterProvider.notifier).update(finalFilter);
    Navigator.of(context).pop();
  }

  void _clearAll() {
    _keywordController.clear();
    ref.read(dateFilterPresetProvider.notifier).setPreset(DateFilterPreset.all);
    ref.read(bookFilterProvider.notifier).reset();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final shelves = ref.watch(shelvesProvider).asData?.value ?? const [];
    final authors =
        ref.watch(distinctAuthorsProvider).asData?.value ?? const <String>[];
    final seriesList =
        ref.watch(distinctSeriesProvider).asData?.value ?? const <String>[];
    final tags =
        ref.watch(distinctTagsProvider).asData?.value ?? const <String>[];

    return SafeArea(
      key: const ValueKey('library-filter-sheet'),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.filter_list_rounded),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Filtrar Acervo nas Prateleiras',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('filter-keyword-input'),
                controller: _keywordController,
                decoration: const InputDecoration(
                  labelText: 'Palavra-chave, assunto ou título',
                  hintText: 'Ex.: arquitetura, filosofia, crônicas...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChip(
                    key: const ValueKey('filter-chip-favorites'),
                    label: const Text('Favoritos'),
                    avatar: const Icon(Icons.star_rounded, size: 18),
                    selected: _draft.onlyFavorites == true,
                    onSelected: (selected) {
                      setState(() {
                        _draft = _draft.copyWith(
                          onlyFavorites: selected ? true : null,
                          clearOnlyFavorites: !selected,
                        );
                      });
                    },
                  ),
                  FilterChip(
                    key: const ValueKey('filter-chip-toread'),
                    label: const Text('Para Ler'),
                    avatar: const Icon(Icons.bookmark_add_outlined, size: 18),
                    selected: _draft.onlyToRead == true,
                    onSelected: (selected) {
                      setState(() {
                        _draft = _draft.copyWith(
                          onlyToRead: selected ? true : null,
                          clearOnlyToRead: !selected,
                        );
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                key: const ValueKey('filter-dropdown-shelf'),
                isExpanded: true,
                initialValue: shelves.any((s) => s.id == _draft.shelfId)
                    ? _draft.shelfId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Tema / Prateleira',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Todos os temas/prateleiras'),
                  ),
                  for (final s in shelves)
                    DropdownMenuItem<String?>(
                      value: s.id,
                      child: Text(s.name),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    _draft = _draft.copyWith(
                      shelfId: value,
                      clearShelf: value == null,
                    );
                  });
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: const ValueKey('filter-dropdown-author'),
                isExpanded: true,
                initialValue:
                    authors.contains(_draft.author) ? _draft.author : null,
                decoration: const InputDecoration(
                  labelText: 'Autor',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Todos os autores'),
                  ),
                  for (final a in authors)
                    DropdownMenuItem<String?>(
                      value: a,
                      child: Text(a),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    _draft = _draft.copyWith(
                      author: value,
                      clearAuthor: value == null,
                    );
                  });
                },
              ),
              if (authors.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    'Nenhum autor detectado ainda — use "Reanalisar autores e títulos" em Configurações.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: const ValueKey('filter-dropdown-tag'),
                isExpanded: true,
                initialValue: tags.contains(_draft.tag) ? _draft.tag : null,
                decoration: const InputDecoration(
                  labelText: 'Assunto / Tag',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Todos os assuntos'),
                  ),
                  for (final t in tags)
                    DropdownMenuItem<String?>(
                      value: t,
                      child: Text(t),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    _draft = _draft.copyWith(
                      tag: value,
                      clearTag: value == null,
                    );
                  });
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: const ValueKey('filter-dropdown-series'),
                isExpanded: true,
                initialValue: seriesList.contains(_draft.seriesName)
                    ? _draft.seriesName
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Série / Coleção',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Todas as séries'),
                  ),
                  for (final s in seriesList)
                    DropdownMenuItem<String?>(
                      value: s,
                      child: Text(s),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    _draft = _draft.copyWith(
                      seriesName: value,
                      clearSeriesName: value == null,
                    );
                  });
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<ReadingStatus?>(
                      key: const ValueKey('filter-dropdown-status'),
                      isExpanded: true,
                      initialValue: _draft.status,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem<ReadingStatus?>(
                          value: null,
                          child: Text('Todos'),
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
                        setState(() {
                          _draft = _draft.copyWith(
                            status: value,
                            clearStatus: value == null,
                          );
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<BooksSortOrder>(
                      key: const ValueKey('filter-dropdown-sort'),
                      isExpanded: true,
                      initialValue: _draft.sortOrder,
                      decoration: const InputDecoration(
                        labelText: 'Ordenar por',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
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
                        setState(() {
                          _draft = _draft.copyWith(sortOrder: value);
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<DateFilterPreset>(
                key: const ValueKey('filter-dropdown-date'),
                isExpanded: true,
                initialValue: _datePreset,
                decoration: const InputDecoration(
                  labelText: 'Data de importação',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final preset in DateFilterPreset.values)
                    DropdownMenuItem<DateFilterPreset>(
                      value: preset,
                      child: Text(preset.label),
                    ),
                ],
                onChanged: (preset) {
                  if (preset != null) {
                    setState(() => _datePreset = preset);
                  }
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('filter-clear-button'),
                    onPressed: _clearAll,
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Limpar filtros'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('filter-apply-button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppPalettes.ribbonRed,
                      ),
                      onPressed: _apply,
                      icon: const Icon(Icons.check),
                      label: const Text('Aplicar filtros'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import '../../../core/database/daos/books_dao.dart';
import '../../../core/database/tables/tables.dart';

/// Preset date ranges offered in the bookshelf filter bar.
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

/// Pure domain state combining the active SQL [BookFilter] with its UI
/// [DateFilterPreset] so DI and domain layers remain independent of widgets.
class LibraryFilterState {
  const LibraryFilterState({
    this.filter = const BookFilter(),
    this.datePreset = DateFilterPreset.all,
  });

  final BookFilter filter;
  final DateFilterPreset datePreset;

  bool get hasActiveFilter =>
      filter.author != null ||
      filter.status != null ||
      filter.shelfId != null ||
      filter.onlyFavorites == true ||
      filter.onlyToRead == true ||
      filter.seriesName != null ||
      filter.tag != null ||
      (filter.keyword != null && filter.keyword!.trim().isNotEmpty) ||
      datePreset != DateFilterPreset.all;

  LibraryFilterState copyWith({
    BookFilter? filter,
    DateFilterPreset? datePreset,
  }) {
    return LibraryFilterState(
      filter: filter ?? this.filter,
      datePreset: datePreset ?? this.datePreset,
    );
  }

  LibraryFilterState withAuthor(String? author) {
    return copyWith(
      filter: filter.copyWith(author: author, clearAuthor: author == null),
    );
  }

  LibraryFilterState withStatus(ReadingStatus? status) {
    return copyWith(
      filter: filter.copyWith(status: status, clearStatus: status == null),
    );
  }

  LibraryFilterState withDatePreset(
    DateFilterPreset preset, {
    DateTime? now,
  }) {
    final range = preset.toDateRange(now ?? DateTime.now());
    return LibraryFilterState(
      datePreset: preset,
      filter: BookFilter(
        author: filter.author,
        status: filter.status,
        shelfId: filter.shelfId,
        onlyFavorites: filter.onlyFavorites,
        onlyToRead: filter.onlyToRead,
        seriesName: filter.seriesName,
        tag: filter.tag,
        keyword: filter.keyword,
        sortOrder: filter.sortOrder,
        addedAfter: range.after,
        addedBefore: range.before,
      ),
    );
  }

  LibraryFilterState reset() => const LibraryFilterState();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LibraryFilterState &&
        other.filter == filter &&
        other.datePreset == datePreset;
  }

  @override
  int get hashCode => Object.hash(filter, datePreset);
}

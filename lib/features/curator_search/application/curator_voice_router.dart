import '../../../core/database/app_database.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../../core/database/tables/tables.dart';

/// Actions the Curator can take from a voice/text assistant request.
enum CuratorIntentKind {
  filterShelves,
  clearFilters,
  semanticSearch,
  greetingOnly,
}

/// Structured command produced by [CuratorVoiceRouter] matching the exact filter
/// capabilities available in the top-right shelf filter button.
class CuratorVoiceAction {
  const CuratorVoiceAction({
    required this.kind,
    required this.spokenFeedback,
    this.filter,
    this.searchQuery,
  });

  final CuratorIntentKind kind;
  final String spokenFeedback;
  final BookFilter? filter;
  final String? searchQuery;
}

/// Translates natural Portuguese commands spoken or typed to the Curator into
/// [BookFilter] updates for the background shelves or hybrid RAG queries.
class CuratorVoiceRouter {
  const CuratorVoiceRouter._();

  static CuratorVoiceAction route(
    String rawCommand, {
    required BookFilter currentFilter,
    List<Shelf> shelves = const [],
    List<String> authors = const [],
    List<String> series = const [],
    List<String> tags = const [],
  }) {
    final trimmed = rawCommand.trim();
    if (trimmed.isEmpty) {
      return const CuratorVoiceAction(
        kind: CuratorIntentKind.greetingOnly,
        spokenFeedback: 'Olá, como posso ajudar?',
      );
    }

    final norm = _normalize(trimmed);

    if (norm.contains('limpar filtro') ||
        norm.contains('todos os livros') ||
        norm.contains('mostrar tudo') ||
        norm == 'limpar') {
      return const CuratorVoiceAction(
        kind: CuratorIntentKind.clearFilters,
        filter: BookFilter(),
        spokenFeedback: 'Pronto, removi todos os filtros das prateleiras.',
      );
    }

    var next = currentFilter;
    var appliedFilter = false;
    final parts = <String>[];

    if (norm.contains('favorit')) {
      next = next.copyWith(onlyFavorites: true);
      appliedFilter = true;
      parts.add('Favoritos');
    }

    if (norm.contains('para ler') || norm.contains('lista de leitura')) {
      next = next.copyWith(onlyToRead: true);
      appliedFilter = true;
      parts.add('Para Ler');
    }

    if (norm.contains('concluid') || norm.contains('terminad')) {
      next = next.copyWith(status: ReadingStatus.completed);
      appliedFilter = true;
      parts.add('Concluídos');
    } else if (norm.contains('nao lido') || norm.contains('sem ler')) {
      next = next.copyWith(status: ReadingStatus.unread);
      appliedFilter = true;
      parts.add('Não lidos');
    } else if (norm.contains('em andamento') || norm.contains('lendo')) {
      next = next.copyWith(status: ReadingStatus.inProgress);
      appliedFilter = true;
      parts.add('Em andamento');
    }

    for (final shelf in shelves) {
      final shelfNorm = _normalize(shelf.name);
      if (shelfNorm.length >= 3 && norm.contains(shelfNorm)) {
        next = next.copyWith(shelfId: shelf.id);
        appliedFilter = true;
        parts.add('prateleira "${shelf.name}"');
        break;
      }
    }

    for (final author in authors) {
      final authorNorm = _normalize(author);
      if (authorNorm.length >= 3 && norm.contains(authorNorm)) {
        next = next.copyWith(author: author);
        appliedFilter = true;
        parts.add('autor $author');
        break;
      }
    }

    for (final s in series) {
      final seriesNorm = _normalize(s);
      if (seriesNorm.length >= 3 && norm.contains(seriesNorm)) {
        next = next.copyWith(seriesName: s);
        appliedFilter = true;
        parts.add('série "$s"');
        break;
      }
    }

    for (final tag in tags) {
      final tagNorm = _normalize(tag);
      if (tagNorm.length >= 3 && norm.contains(tagNorm)) {
        next = next.copyWith(tag: tag);
        appliedFilter = true;
        parts.add('assunto "$tag"');
        break;
      }
    }

    // Explicit keyword / subject filter requests, e.g.:
    // "filtrar palavra-chave arquitetura" or "mostrar assunto fisica"
    final kwMatch = RegExp(
      r'(?:palavra[- ]chave|assunto|tema|filtrar(?:\s+por)?)\s+([a-z0-9\s\-]{3,})',
    ).firstMatch(norm);
    if (!appliedFilter && kwMatch != null) {
      final kw = kwMatch.group(1)?.trim() ?? '';
      if (kw.isNotEmpty) {
        next = next.copyWith(keyword: kw);
        appliedFilter = true;
        parts.add('palavra-chave "$kw"');
      }
    }

    if (appliedFilter) {
      return CuratorVoiceAction(
        kind: CuratorIntentKind.filterShelves,
        filter: next,
        spokenFeedback: 'Filtrando as prateleiras por ${parts.join(', ')}.',
      );
    }

    return CuratorVoiceAction(
      kind: CuratorIntentKind.semanticSearch,
      searchQuery: trimmed,
      spokenFeedback: 'Buscando "$trimmed" no seu acervo...',
    );
  }

  static String _normalize(String raw) {
    const map = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ï': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ú': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    final out = StringBuffer();
    for (final rune in raw.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      out.write(map[ch] ?? ch);
    }
    return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

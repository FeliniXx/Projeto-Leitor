/// Tallies a multi-file import so the user gets a single, short message.
class ImportBatchSummary {
  int imported = 0;
  int reconnected = 0;
  int duplicates = 0;
  int failed = 0;

  int get total => imported + reconnected + duplicates + failed;

  void record({required bool wasDuplicate, required bool wasReconnected}) {
    if (wasReconnected) {
      reconnected++;
    } else if (wasDuplicate) {
      duplicates++;
    } else {
      imported++;
    }
  }

  /// Message shown when the import ends, or `null` when nothing was picked.
  String? get message {
    if (total == 0) return null;
    if (total == 1) {
      if (failed == 1) return 'Não foi possível importar o PDF.';
      if (reconnected == 1) {
        return 'PDF reconectado! Progresso, marcadores e anotações restaurados.';
      }
      if (duplicates == 1) return 'Este livro já está na sua estante.';
      return 'Livro importado para a estante.';
    }
    String count(int n, String one, String many) => n == 1 ? one : many;
    return [
      if (imported > 0)
        '$imported ${count(imported, 'livro importado', 'livros importados')}',
      if (reconnected > 0)
        '$reconnected ${count(reconnected, 'reconectado', 'reconectados')}',
      if (duplicates > 0)
        '$duplicates ${count(duplicates, 'já estava na estante', 'já estavam na estante')}',
      if (failed > 0)
        '$failed ${count(failed, 'não pôde ser importado', 'não puderam ser importados')}',
    ].join(' · ');
  }
}

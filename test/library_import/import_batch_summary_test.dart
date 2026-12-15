import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/features/library_import/domain/import_batch_summary.dart';

void main() {
  test('single files keep the detailed messages', () {
    expect(ImportBatchSummary().message, isNull);
    expect(
      (ImportBatchSummary()..record(wasDuplicate: true, wasReconnected: false))
          .message,
      'Este livro já está na sua estante.',
    );
    expect((ImportBatchSummary()..failed = 1).message,
        'Não foi possível importar o PDF.');
  });

  test('batches are summarised in one line', () {
    final summary = ImportBatchSummary()
      ..record(wasDuplicate: false, wasReconnected: false)
      ..record(wasDuplicate: false, wasReconnected: false)
      ..record(wasDuplicate: true, wasReconnected: false)
      ..failed = 1;
    expect(
      summary.message,
      '2 livros importados · 1 já estava na estante · 1 não pôde ser importado',
    );
  });
}

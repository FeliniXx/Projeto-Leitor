import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/storage/file_vault.dart';

void main() {
  late Directory tempDir;
  late FileVault vault;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('file_vault_test_');
    vault = FileVault(rootDirectoryProvider: () async => tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('computes deterministic SHA-256 and stores PDF & cover once', () async {
    final source = File('${tempDir.path}/sample.pdf');
    await source.writeAsBytes([1, 2, 3, 4, 5]);

    final hash1 = await vault.computeSha256(source);
    final hash2 = await vault.computeSha256(source);
    expect(hash1, equals(hash2));
    expect(hash1.length, equals(64));

    final storedPath = await vault.storePdf(
      sourceFile: source,
      fileHash: hash1,
    );
    expect(await File(storedPath).exists(), isTrue);

    final coverPath = await vault.storeCoverPng(
      fileHash: hash1,
      pngBytes: Uint8List.fromList([137, 80, 78, 71]),
    );
    expect(await File(coverPath).exists(), isTrue);
  });
}

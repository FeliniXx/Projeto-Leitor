import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/features/curator_search/domain/curator_avatar_config.dart';

void main() {
  test('every character ships its entrance video and portrait', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final character in CuratorCharacter.values) {
      for (final asset in [
        character.entranceVideoAsset,
        character.portraitAsset,
      ]) {
        expect(File(asset).existsSync(), isTrue, reason: asset);
        final folder = asset.substring(0, asset.lastIndexOf('/') + 1);
        expect(pubspec, contains('- $folder'), reason: folder);
      }
    }
  });

  test('the chosen character survives saving and old profiles default', () {
    const config = CuratorAvatarConfig(character: CuratorCharacter.bookseller);
    expect(
      CuratorAvatarConfig.fromJsonString(config.toJsonString()).character,
      CuratorCharacter.bookseller,
    );
    expect(
      CuratorAvatarConfig.fromJsonString('{"body":"owl"}').character,
      CuratorCharacter.librarian,
    );
    // The Professor was retired: whoever had chosen him meets the librarian.
    expect(
      CuratorAvatarConfig.fromJsonString('{"character":"professor"}').character,
      CuratorCharacter.librarian,
    );
    expect(
      CuratorCharacter.values.map((c) => c.storageValue),
      isNot(contains('professor')),
    );
  });
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Carries what the reader says to the curator ("Ei, Curador, ...") to the
/// book being read, so the answer comes over the page instead of the
/// library underneath it.
class ReaderVoiceChannel {
  final StreamController<String> _questions =
      StreamController<String>.broadcast();
  int _readers = 0;

  /// Whether a book is open in the reader to take the question.
  bool get hasReader => _readers > 0;

  /// Questions said aloud while reading (empty: the curator was only
  /// called).
  Stream<String> get questions => _questions.stream;

  void attach() => _readers++;

  void detach() {
    if (_readers > 0) _readers--;
  }

  void ask(String question) => _questions.add(question);

  Future<void> dispose() => _questions.close();
}

final readerVoiceChannelProvider = Provider<ReaderVoiceChannel>((ref) {
  final channel = ReaderVoiceChannel();
  ref.onDispose(() => unawaited(channel.dispose()));
  return channel;
});

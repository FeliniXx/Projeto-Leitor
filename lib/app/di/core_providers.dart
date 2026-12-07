/// Test-safe DI barrel exporting all non-PDFium Riverpod providers.
///
/// Kept free of `package:pdfrx` and `presentation/` widget imports so domain and
/// DAO providers can be cleanly tested without native PDFium bindings.
library;

export 'ai_curator_providers.dart';
export 'bookshelf_providers.dart';
export 'database_providers.dart';
export 'reader_providers.dart';
export 'settings_providers.dart';
export 'sync_providers.dart';
export 'tts_focus_providers.dart';

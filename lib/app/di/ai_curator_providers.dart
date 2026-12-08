import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../features/ai_indexing/application/auto_shelf_service.dart';
import '../../features/ai_indexing/domain/embedding_provider.dart';
import '../../features/ai_indexing/domain/llm_client.dart';
import '../../features/ai_indexing/domain/ocr_text_recognizer.dart';
import '../../features/curator_search/domain/hybrid_search_engine.dart';
import 'database_providers.dart';

/// Optional build-time Gemini API key (`--dart-define=GEMINI_API_KEY=...`).
const String kGeminiApiKey =
    String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
const String kGeminiModel =
    String.fromEnvironment('GEMINI_MODEL', defaultValue: 'gemini-2.5-flash');

final geminiApiKeyProvider = Provider<String>((ref) => kGeminiApiKey);

final embeddingProvider = Provider<EmbeddingProvider>((ref) {
  return const LocalSemanticEmbeddingProvider();
});

final llmClientProvider = Provider<LlmClient>((ref) {
  final apiKey = ref.watch(geminiApiKeyProvider).trim();
  if (apiKey.isNotEmpty) {
    return GeminiLlmClient(apiKey: apiKey, model: kGeminiModel);
  }
  return const OfflineCuratorLlmClient();
});

final autoShelfServiceProvider = Provider<AutoShelfService>((ref) {
  return AutoShelfService(
    curatorDao: ref.watch(curatorDaoProvider),
    searchDao: ref.watch(searchDaoProvider),
    booksDao: ref.watch(booksDaoProvider),
    llmClient: ref.watch(llmClientProvider),
  );
});

final hybridSearchEngineProvider = Provider<HybridSearchEngine>((ref) {
  return HybridSearchEngine(
    searchDao: ref.watch(searchDaoProvider),
    embeddingProvider: ref.watch(embeddingProvider),
  );
});

final curatorProfileProvider = StreamProvider<CuratorProfile?>((ref) {
  return ref.watch(curatorDaoProvider).watchProfile();
});

final ocrTextRecognizerProvider = Provider<OcrTextRecognizer>((ref) {
  return const MethodChannelOcrTextRecognizer();
});

final pendingAiEnrichmentCountProvider = StreamProvider<int>((ref) {
  return ref.watch(curatorDaoProvider).watchPendingAiEnrichmentCount();
});

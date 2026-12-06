import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../features/ai_indexing/application/auto_shelf_service.dart';
import '../../features/ai_indexing/domain/embedding_provider.dart';
import '../../features/ai_indexing/domain/llm_client.dart';
import '../../features/curator_search/domain/hybrid_search_engine.dart';
import 'database_providers.dart';

final embeddingProvider = Provider<EmbeddingProvider>((ref) {
  return const LocalSemanticEmbeddingProvider();
});

final llmClientProvider = Provider<LlmClient>((ref) {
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

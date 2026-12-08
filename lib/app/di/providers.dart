import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/ai_indexing/application/book_indexing_pipeline.dart';
import '../../features/ai_indexing/data/pdfrx_page_text_extractor.dart';
import '../../features/library_import/application/import_book_service.dart';
import '../../features/library_import/data/pdfium_metadata_extractor.dart';
import '../../features/library_import/domain/pdf_metadata_extractor.dart';
import 'core_providers.dart';

export 'core_providers.dart';

final pdfMetadataExtractorProvider = Provider<PdfMetadataExtractor>((ref) {
  return const PdfiumMetadataExtractor();
});

final pdfPageTextExtractorProvider = Provider<PdfPageTextExtractor>((ref) {
  return PdfrxPageTextExtractor(
    ocrRecognizer: ref.watch(ocrTextRecognizerProvider),
  );
});

final bookIndexingPipelineProvider = Provider<BookIndexingPipeline>((ref) {
  return BookIndexingPipeline(
    searchDao: ref.watch(searchDaoProvider),
    embeddingProvider: ref.watch(embeddingProvider),
    autoShelfService: ref.watch(autoShelfServiceProvider),
    pageTextExtractor: ref.watch(pdfPageTextExtractorProvider),
  );
});

final importBookServiceProvider = Provider<ImportBookService>((ref) {
  return ImportBookService(
    booksDao: ref.watch(booksDaoProvider),
    fileVault: ref.watch(fileVaultProvider),
    metadataExtractor: ref.watch(pdfMetadataExtractorProvider),
    indexingPipeline: ref.watch(bookIndexingPipelineProvider),
  );
});

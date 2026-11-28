import 'dart:typed_data';

/// Metadata and cover thumbnail extracted locally from an imported PDF.
class ExtractedPdfMetadata {
  const ExtractedPdfMetadata({
    required this.title,
    required this.pageCount,
    required this.spineColorHex,
    this.author,
    this.coverPngBytes,
  });

  final String title;
  final String? author;
  final int pageCount;
  final String spineColorHex;
  final Uint8List? coverPngBytes;
}

/// Extracts offline metadata and page-1 cover thumbnail from a local PDF path.
abstract interface class PdfMetadataExtractor {
  Future<ExtractedPdfMetadata> extract({
    required String pdfPath,
    required String fallbackFileName,
    required String fileHash,
  });
}

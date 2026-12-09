import 'dart:ui' as ui;

import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';

import '../domain/pdf_metadata_extractor.dart';
import '../domain/spine_color_extractor.dart';

/// PDFium-backed implementation of [PdfMetadataExtractor] using `pdfrx`.
class PdfiumMetadataExtractor implements PdfMetadataExtractor {
  const PdfiumMetadataExtractor({this.coverTargetWidth = 640});

  final int coverTargetWidth;

  @override
  Future<ExtractedPdfMetadata> extract({
    required String pdfPath,
    required String fallbackFileName,
    required String fileHash,
  }) async {
    final document = await PdfDocument.openFile(pdfPath);
    try {
      final pageCount = document.pages.length;
      final cleanTitle = _humanizeFileName(fallbackFileName);

      if (pageCount == 0) {
        return ExtractedPdfMetadata(
          title: cleanTitle,
          pageCount: 0,
          spineColorHex: SpineColorExtractor.fallbackForSeed(fileHash),
        );
      }

      final firstPage = document.pages.first;
      final aspectRatio =
          firstPage.width > 0 ? firstPage.height / firstPage.width : 1.414;
      final targetHeight =
          (coverTargetWidth * aspectRatio).round().clamp(1, 1600);

      final pdfImage = await firstPage.render(
        width: coverTargetWidth,
        height: targetHeight,
      );

      if (pdfImage == null) {
        return ExtractedPdfMetadata(
          title: cleanTitle,
          pageCount: pageCount,
          spineColorHex: SpineColorExtractor.fallbackForSeed(fileHash),
        );
      }

      ui.Image? uiImage;
      try {
        final spineHex = SpineColorExtractor.fromBgra8888(
          pdfImage.pixels,
          fallbackSeed: fileHash,
        );
        uiImage = await pdfImage.createImage();
        final byteData =
            await uiImage.toByteData(format: ui.ImageByteFormat.png);

        return ExtractedPdfMetadata(
          title: cleanTitle,
          pageCount: pageCount,
          spineColorHex: spineHex,
          coverPngBytes: byteData?.buffer.asUint8List(),
        );
      } finally {
        uiImage?.dispose();
        pdfImage.dispose();
      }
    } finally {
      await document.dispose();
    }
  }

  static String _humanizeFileName(String fileName) {
    final withoutExt = p.basenameWithoutExtension(fileName);
    final normalized = withoutExt.replaceAll(RegExp(r'[_-]+'), ' ').trim();
    return normalized.isEmpty ? 'Livro sem título' : normalized;
  }
}

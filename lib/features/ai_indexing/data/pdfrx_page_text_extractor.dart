import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import '../application/book_indexing_pipeline.dart';
import '../domain/ocr_text_recognizer.dart';
import '../domain/text_chunker.dart';

/// Minimum trimmed native character count to trust embedded PDF text before
/// falling back to on-device OCR for scanned pages.
const int kMinNativeTextCharsBeforeOcr = 15;

/// Renders a [PdfPage] to capped-resolution PNG bytes for on-device OCR.
Future<Uint8List?> renderPdfPagePngForOcr(
  PdfPage page, {
  double maxDimension = 1200,
}) async {
  if (page.width <= 0 || page.height <= 0) return null;
  final longestSide = page.width > page.height ? page.width : page.height;
  final scale = (maxDimension / longestSide).clamp(1.0, 2.5);
  final targetWidth = (page.width * scale).round().clamp(1, 2400);
  final targetHeight = (page.height * scale).round().clamp(1, 2400);
  final pdfImage = await page.render(
    width: targetWidth,
    height: targetHeight,
  );
  if (pdfImage == null) return null;
  ui.Image? uiImage;
  try {
    uiImage = await pdfImage.createImage();
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    uiImage?.dispose();
    pdfImage.dispose();
  }
}

/// Extracts page-by-page plain text and chapter titles from a local PDF file,
/// falling back to 100% offline on-device OCR for scanned image pages.
class PdfrxPageTextExtractor implements PdfPageTextExtractor {
  const PdfrxPageTextExtractor({this.ocrRecognizer});

  final OcrTextRecognizer? ocrRecognizer;

  @override
  Future<List<PageTextEntry>> extractPages(String pdfPath) async {
    final document = await PdfDocument.openFile(pdfPath);
    try {
      final outline = await document.loadOutline();
      final pageToChapter = _mapOutlineToPages(outline);
      final pages = <PageTextEntry>[];
      String? currentChapter;

      for (final page in document.pages) {
        if (pageToChapter.containsKey(page.pageNumber)) {
          currentChapter = pageToChapter[page.pageNumber];
        }
        final pageText = await page.loadText();
        var extractedText = pageText?.fullText ?? '';

        if (extractedText.trim().length < kMinNativeTextCharsBeforeOcr &&
            ocrRecognizer != null) {
          try {
            final pngBytes = await renderPdfPagePngForOcr(page);
            if (pngBytes != null && pngBytes.isNotEmpty) {
              final ocrResult =
                  await ocrRecognizer!.recognizePngBytes(pngBytes);
              if (!ocrResult.isEmpty) {
                extractedText = ocrResult.fullText;
              }
            }
          } catch (_) {
            // Preserve existing text when OCR fails on an individual page.
          }
        }

        pages.add(
          PageTextEntry(
            pageNumber: page.pageNumber,
            text: extractedText,
            chapterTitle: currentChapter,
          ),
        );
      }
      return pages;
    } finally {
      await document.dispose();
    }
  }

  Map<int, String> _mapOutlineToPages(List<PdfOutlineNode> nodes) {
    final map = <int, String>{};
    void walk(List<PdfOutlineNode> items) {
      for (final node in items) {
        final destPage = node.dest?.pageNumber;
        if (destPage != null && node.title.trim().isNotEmpty) {
          map.putIfAbsent(destPage, () => node.title.trim());
        }
        if (node.children.isNotEmpty) {
          walk(node.children);
        }
      }
    }

    walk(nodes);
    return map;
  }
}

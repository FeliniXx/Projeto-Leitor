import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import '../domain/pdf_document_metadata_parser.dart';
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
    final headerAndTrailer = await _readHeaderAndTrailerSlices(pdfPath);
    final document = await PdfDocument.openFile(pdfPath);
    try {
      final pageCount = document.pages.length;
      final frontPagesText = <String>[];
      final samplePages = math.min(6, pageCount);
      for (var i = 0; i < samplePages; i++) {
        try {
          final pageText =
              await document.pages[i].loadStructuredText(ensureLoaded: true);
          if (pageText.fullText.trim().isNotEmpty) {
            frontPagesText.add(pageText.fullText);
          }
        } catch (_) {
          // Scanned or protected page without structured text layer.
        }
      }

      final identity = PdfDocumentMetadataParser.resolve(
        fallbackFileName: fallbackFileName,
        rawHeaderBytes: headerAndTrailer.header,
        rawTrailerBytes: headerAndTrailer.trailer,
        frontPagesText: frontPagesText,
      );

      if (pageCount == 0) {
        return ExtractedPdfMetadata(
          title: identity.title,
          author: identity.author,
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
          title: identity.title,
          author: identity.author,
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
          title: identity.title,
          author: identity.author,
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

  static Future<({Uint8List? header, Uint8List? trailer})>
      _readHeaderAndTrailerSlices(String pdfPath) async {
    try {
      final file = File(pdfPath);
      if (!await file.exists()) return (header: null, trailer: null);
      final raf = await file.open();
      try {
        final length = await raf.length();
        if (length <= 0) return (header: null, trailer: null);

        final headerLen = math.min(65536, length);
        await raf.setPosition(0);
        final header = await raf.read(headerLen);

        Uint8List? trailer;
        if (length > headerLen) {
          final trailerLen = math.min(131072, length);
          await raf.setPosition(length - trailerLen);
          trailer = await raf.read(trailerLen);
        }
        return (header: header, trailer: trailer);
      } finally {
        await raf.close();
      }
    } catch (_) {
      return (header: null, trailer: null);
    }
  }
}

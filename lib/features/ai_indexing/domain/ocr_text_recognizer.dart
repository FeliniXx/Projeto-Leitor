import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/platform/platform_channels.dart';
import '../../annotations/domain/text_line_index.dart';

/// A single recognized line of text in normalized `[0..1]` image coordinates
/// (top-left origin: `left`, `top`, `right`, `bottom`).
@immutable
class OcrTextLine {
  const OcrTextLine({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  factory OcrTextLine.fromMap(Map<Object?, Object?> map) {
    return OcrTextLine(
      text: (map['text'] as String? ?? '').trim(),
      left: ((map['left'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      top: ((map['top'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      right: ((map['right'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      bottom: ((map['bottom'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
    );
  }

  /// Converts normalized top-left `[0..1]` coordinates into PDF points
  /// (bottom-left origin: `top >= bottom`) used by [TextLineIndex] and S Pen snapping.
  TextFragmentBox toPdfTextFragment({
    required double pageWidth,
    required double pageHeight,
  }) {
    final pdfLeft = left * pageWidth;
    final pdfRight = right * pageWidth;
    final pdfTop = (1.0 - top) * pageHeight;
    final pdfBottom = (1.0 - bottom) * pageHeight;
    final bounds = TextRect(
      pdfLeft < pdfRight ? pdfLeft : pdfRight,
      pdfTop > pdfBottom ? pdfTop : pdfBottom,
      pdfRight > pdfLeft ? pdfRight : pdfLeft,
      pdfBottom < pdfTop ? pdfBottom : pdfTop,
    );

    final charCount = text.length;
    final charRects = <TextRect>[];
    if (charCount > 0) {
      final charWidth = (bounds.right - bounds.left) / charCount;
      for (var i = 0; i < charCount; i++) {
        final charLeft = bounds.left + (charWidth * i);
        charRects.add(
          TextRect(
            charLeft,
            bounds.top,
            charLeft + charWidth,
            bounds.bottom,
          ),
        );
      }
    }

    return TextFragmentBox(
      text: text,
      bounds: bounds,
      charRects: charRects,
    );
  }
}

/// OCR output for a single rendered PDF page.
@immutable
class OcrPageResult {
  const OcrPageResult({
    required this.fullText,
    required this.lines,
  });

  static const OcrPageResult empty = OcrPageResult(
    fullText: '',
    lines: <OcrTextLine>[],
  );

  final String fullText;
  final List<OcrTextLine> lines;

  bool get isEmpty => fullText.trim().isEmpty;

  factory OcrPageResult.fromMap(Map<Object?, Object?> map) {
    final rawLines = map['lines'];
    final parsedLines = <OcrTextLine>[];
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is Map<Object?, Object?>) {
          final line = OcrTextLine.fromMap(item);
          if (line.text.isNotEmpty) {
            parsedLines.add(line);
          }
        }
      }
    }
    final rawText = (map['text'] as String? ?? '').trim();
    final fullText = rawText.isNotEmpty
        ? rawText
        : parsedLines.map((line) => line.text).join('\n').trim();
    return OcrPageResult(
      fullText: fullText,
      lines: List<OcrTextLine>.unmodifiable(parsedLines),
    );
  }

  /// Builds a [TextLineIndex] mapped into PDF coordinates for S Pen magnetic
  /// snapping and OCR text highlighting.
  TextLineIndex toTextLineIndex({
    required double pageWidth,
    required double pageHeight,
  }) {
    final fragments = lines
        .where((line) => line.text.trim().isNotEmpty)
        .map(
          (line) => line.toPdfTextFragment(
            pageWidth: pageWidth,
            pageHeight: pageHeight,
          ),
        )
        .toList(growable: false);
    return TextLineIndex(fragments: fragments);
  }
}

/// Contract for 100% offline on-device OCR on rendered page PNG bytes.
abstract class OcrTextRecognizer {
  Future<OcrPageResult> recognizePngBytes(Uint8List pngBytes);
}

/// Native MethodChannel bridge backed by Google ML Kit (Android) and
/// Apple Vision `VNRecognizeTextRequest` (iOS).
class MethodChannelOcrTextRecognizer implements OcrTextRecognizer {
  const MethodChannelOcrTextRecognizer({
    MethodChannel? channel,
  }) : _channel = channel;

  static const MethodChannel _defaultChannel =
      MethodChannel(PlatformChannels.ocr);

  final MethodChannel? _channel;

  MethodChannel get _effectiveChannel => _channel ?? _defaultChannel;

  @override
  Future<OcrPageResult> recognizePngBytes(Uint8List pngBytes) async {
    if (pngBytes.isEmpty) return OcrPageResult.empty;
    try {
      final result = await _effectiveChannel.invokeMapMethod<Object?, Object?>(
        'recognizeText',
        <String, Object?>{'pngBytes': pngBytes},
      );
      if (result == null) return OcrPageResult.empty;
      return OcrPageResult.fromMap(result);
    } on MissingPluginException {
      return OcrPageResult.empty;
    } on PlatformException {
      return OcrPageResult.empty;
    }
  }
}

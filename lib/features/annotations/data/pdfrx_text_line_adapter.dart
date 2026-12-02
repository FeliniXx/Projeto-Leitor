import 'package:pdfrx/pdfrx.dart';

import '../domain/text_line_index.dart';

/// Maps `pdfrx` [PdfPageText] fragments into engine-agnostic [TextFragmentBox]es
/// for [TextLineIndex].
class PdfrxTextLineAdapter {
  const PdfrxTextLineAdapter._();

  static TextRect _toTextRect(PdfRect r) =>
      TextRect(r.left, r.top, r.right, r.bottom);

  static TextLineIndex buildIndex(PdfPageText pageText) {
    final boxes = pageText.fragments
        .map(
          (f) => TextFragmentBox(
            text: f.text,
            bounds: _toTextRect(f.bounds),
            charRects: f.charRects.map(_toTextRect).toList(growable: false),
          ),
        )
        .toList(growable: false);
    return TextLineIndex(fragments: boxes);
  }
}

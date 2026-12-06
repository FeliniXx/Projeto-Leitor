import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/annotations_dao.dart';
import '../../../annotations/domain/text_line_index.dart';
import '../../../annotations/presentation/annotation_canvas_layer.dart';
import '../../../annotations/presentation/sticky_note_overlay.dart';
import '../../../tts_audio/presentation/tts_highlight_overlay.dart';
import '../../application/reader_controller.dart';

/// Per-page interactive overlay stack isolated inside a [RepaintBoundary] so
/// active S Pen drawing, ink color/width switches, and TTS highlights never
/// repaint or rebuild the underlying PDF page image.
class ReaderOverlaysStack extends StatelessWidget {
  const ReaderOverlaysStack({
    super.key,
    required this.bookId,
    required this.pageNumber,
    required this.pageWidthPt,
    required this.pageHeightPt,
    required this.annotationsDao,
    required this.lineIndexFuture,
    required this.controller,
  });

  final String bookId;
  final int pageNumber;
  final double pageWidthPt;
  final double pageHeightPt;
  final AnnotationsDao annotationsDao;
  final Future<TextLineIndex> lineIndexFuture;
  final ReaderController controller;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<ReaderToolState>(
        valueListenable: controller.toolState,
        builder: (context, tools, _) {
          return ValueListenableBuilder<double>(
            valueListenable: controller.zoomScale,
            builder: (context, zoom, _) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  TtsHighlightOverlay(pageNumber: pageNumber),
                  FutureBuilder<TextLineIndex>(
                    future: lineIndexFuture,
                    builder: (context, lineSnap) {
                      return StreamBuilder<List<Annotation>>(
                        stream: annotationsDao.watchPageAnnotations(
                          bookId,
                          pageNumber,
                        ),
                        builder: (context, annSnap) {
                          return AnnotationCanvasLayer(
                            pageWidthPt: pageWidthPt,
                            pageHeightPt: pageHeightPt,
                            lineIndex: lineSnap.data,
                            toolMode: tools.toolMode,
                            stylusOnlyMode: tools.stylusOnlyMode,
                            inkColorHex: tools.inkColorHex,
                            highlightColorHex: tools.highlightColorHex,
                            strokeWidth: tools.strokeWidth,
                            zoomScale: zoom,
                            committedAnnotations: annSnap.data ?? const [],
                            onCommitInkStroke: (stroke) =>
                                controller.commitInkStroke(pageNumber, stroke),
                            onCommitMagneticHighlight: (highlight) =>
                                controller.commitMagneticHighlight(
                              pageNumber,
                              highlight,
                            ),
                            onEraseAtNormalized: (pt, radius) =>
                                controller.eraseAtNormalized(
                              pageNumber,
                              pt,
                              radius,
                            ),
                            onCreateStickyNoteAtNormalized: (pt) =>
                                controller.createStickyNoteAtNormalized(
                              pageNumber,
                              pt,
                            ),
                            onActiveDrawingChanged: controller.setActiveDrawing,
                          );
                        },
                      );
                    },
                  ),
                  StreamBuilder<List<StickyNote>>(
                    stream: annotationsDao.watchPageStickyNotes(
                      bookId,
                      pageNumber,
                    ),
                    builder: (context, noteSnap) {
                      final notes = noteSnap.data ?? const [];
                      if (notes.isEmpty) return const SizedBox.shrink();
                      return StickyNoteOverlay(
                        notes: notes,
                        initiallyExpandedNoteId: tools.newlyCreatedNoteId,
                        onUpdateContent: annotationsDao.updateStickyNoteContent,
                        onUpdatePosition:
                            annotationsDao.updateStickyNotePosition,
                        onDeleteNote: annotationsDao.softDeleteStickyNote,
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

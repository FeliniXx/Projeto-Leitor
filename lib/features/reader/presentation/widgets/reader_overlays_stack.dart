import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/annotations_dao.dart';
import '../../../annotations/domain/text_line_index.dart';
import '../../../annotations/presentation/annotation_canvas_layer.dart';
import '../../../annotations/presentation/sticky_note_overlay.dart';
import '../../../tts_audio/presentation/tts_highlight_overlay.dart';
import '../../application/reader_controller.dart';

/// Per-page interactive overlay stack isolated inside a [RepaintBoundary] so
/// active S Pen drawing, ink color/width switches, and TTS highlights never
/// repaint or rebuild the underlying PDF page image, and Drift page streams
/// stay cached across S Pen tool updates.
class ReaderOverlaysStack extends StatefulWidget {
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
  State<ReaderOverlaysStack> createState() => _ReaderOverlaysStackState();
}

class _ReaderOverlaysStackState extends State<ReaderOverlaysStack> {
  late Stream<List<Annotation>> _annotationsStream;
  late Stream<List<StickyNote>> _stickyNotesStream;

  @override
  void initState() {
    super.initState();
    _initStreams();
  }

  @override
  void didUpdateWidget(covariant ReaderOverlaysStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookId != widget.bookId ||
        oldWidget.pageNumber != widget.pageNumber ||
        !identical(oldWidget.annotationsDao, widget.annotationsDao)) {
      _initStreams();
    }
  }

  void _initStreams() {
    _annotationsStream = widget.annotationsDao.watchPageAnnotations(
      widget.bookId,
      widget.pageNumber,
    );
    _stickyNotesStream = widget.annotationsDao.watchPageStickyNotes(
      widget.bookId,
      widget.pageNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<ReaderToolState>(
        valueListenable: widget.controller.toolState,
        builder: (context, tools, _) {
          return ValueListenableBuilder<double>(
            valueListenable: widget.controller.zoomScale,
            builder: (context, zoom, _) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  TtsHighlightOverlay(
                    bookId: widget.bookId,
                    pageNumber: widget.pageNumber,
                  ),
                  FutureBuilder<TextLineIndex>(
                    future: widget.lineIndexFuture,
                    builder: (context, lineSnap) {
                      return StreamBuilder<List<Annotation>>(
                        stream: _annotationsStream,
                        builder: (context, annSnap) {
                          return AnnotationCanvasLayer(
                            pageWidthPt: widget.pageWidthPt,
                            pageHeightPt: widget.pageHeightPt,
                            lineIndex: lineSnap.data,
                            toolMode: tools.toolMode,
                            stylusOnlyMode: tools.stylusOnlyMode,
                            inkColorHex: tools.inkColorHex,
                            highlightColorHex: tools.highlightColorHex,
                            strokeWidth: tools.strokeWidth,
                            zoomScale: zoom,
                            committedAnnotations: annSnap.data ?? const [],
                            onCommitInkStroke: (stroke) => widget.controller
                                .commitInkStroke(widget.pageNumber, stroke),
                            onCommitMagneticHighlight: (highlight) =>
                                widget.controller.commitMagneticHighlight(
                              widget.pageNumber,
                              highlight,
                            ),
                            onEraseAtNormalized: (pt, radius) =>
                                widget.controller.eraseAtNormalized(
                              widget.pageNumber,
                              pt,
                              radius,
                            ),
                            onCreateStickyNoteAtNormalized: (pt) =>
                                widget.controller
                                    .createStickyNoteAtNormalized(
                              widget.pageNumber,
                              pt,
                            ),
                            onActiveDrawingChanged:
                                widget.controller.setActiveDrawing,
                          );
                        },
                      );
                    },
                  ),
                  StreamBuilder<List<StickyNote>>(
                    stream: _stickyNotesStream,
                    builder: (context, noteSnap) {
                      final notes = noteSnap.data ?? const [];
                      if (notes.isEmpty) return const SizedBox.shrink();
                      return StickyNoteOverlay(
                        notes: notes,
                        initiallyExpandedNoteId: tools.newlyCreatedNoteId,
                        onUpdateContent:
                            widget.annotationsDao.updateStickyNoteContent,
                        onUpdatePosition:
                            widget.annotationsDao.updateStickyNotePosition,
                        onDeleteNote:
                            widget.annotationsDao.softDeleteStickyNote,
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

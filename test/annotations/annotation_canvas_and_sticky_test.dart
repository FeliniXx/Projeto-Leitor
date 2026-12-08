import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/core/database/app_database.dart';
import 'package:projeto_leitor/features/annotations/domain/ink_stroke.dart';
import 'package:projeto_leitor/features/annotations/domain/text_line_index.dart';
import 'package:projeto_leitor/features/annotations/presentation/annotation_canvas_layer.dart';
import 'package:projeto_leitor/features/annotations/presentation/sticky_note_overlay.dart';

void main() {
  testWidgets('palm rejection ignores touch and accepts stylus in stylus-only mode',
      (tester) async {
    InkStroke? committedStroke;
    MagneticHighlightGeometry? committedHighlight;

    // PDF page 500x500 pt; text at y=[370..400] (top of PDF → UI y=[100..130])
    final lineIndex = TextLineIndex(fragments: [
      const TextFragmentBox(
        text: 'Headline',
        bounds: TextRect(50, 400, 250, 370),
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 500,
              height: 500,
              child: AnnotationCanvasLayer(
                pageWidthPt: 500,
                pageHeightPt: 500,
                lineIndex: lineIndex,
                toolMode: AnnotationToolMode.hybridPen,
                stylusOnlyMode: true,
                inkColorHex: '#1E293B',
                highlightColorHex: '#FFE066',
                strokeWidth: 2.5,
                zoomScale: 1.0,
                committedAnnotations: const [],
                onCommitInkStroke: (s) async => committedStroke = s,
                onCommitMagneticHighlight: (h) async => committedHighlight = h,
                onEraseAtNormalized: (_, __) async {},
                onCreateStickyNoteAtNormalized: (_) async {},
              ),
            ),
          ),
        ),
      ),
    );

    // 1. Touch gesture in white space (margin at 400, 400) must be rejected as palm.
    final touchGesture = await tester.startGesture(
      const Offset(400, 400),
      kind: PointerDeviceKind.touch,
    );
    await touchGesture.moveBy(const Offset(20, 20));
    await touchGesture.up();
    await tester.pump();
    expect(committedStroke, isNull);
    expect(committedHighlight, isNull);

    // 2. Stylus gesture in white space draws freehand ink.
    final stylusInk = await tester.startGesture(
      const Offset(400, 400),
      kind: PointerDeviceKind.stylus,
    );
    await stylusInk.moveBy(const Offset(25, 25));
    await stylusInk.up();
    await tester.pump();
    expect(committedStroke, isNotNull);
    expect(committedStroke!.points.length, greaterThanOrEqualTo(2));

    // 3. Stylus gesture starting on text (PDF y=385 → UI y=500-385=115, x=100) triggers magnetic highlight.
    final stylusHighlight = await tester.startGesture(
      const Offset(100, 115),
      kind: PointerDeviceKind.stylus,
    );
    await stylusHighlight.moveBy(const Offset(80, 0));
    await stylusHighlight.up();
    await tester.pump();
    expect(committedHighlight, isNotNull);
    expect(committedHighlight!.extractedText, 'Headline');
  });

  testWidgets('S Pen side button triggers erase instead of ink stroke',
      (tester) async {
    Offset? erasedPos;
    InkStroke? committedStroke;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              height: 500,
              child: AnnotationCanvasLayer(
                pageWidthPt: 400,
                pageHeightPt: 500,
                lineIndex: null,
                toolMode: AnnotationToolMode.hybridPen,
                stylusOnlyMode: true,
                inkColorHex: '#1E293B',
                highlightColorHex: '#FFE066',
                strokeWidth: 2.5,
                zoomScale: 1.0,
                committedAnnotations: const [],
                onCommitInkStroke: (s) async => committedStroke = s,
                onCommitMagneticHighlight: (_) async {},
                onEraseAtNormalized: (pos, _) async => erasedPos = pos,
                onCreateStickyNoteAtNormalized: (_) async {},
              ),
            ),
          ),
        ),
      ),
    );

    final sideErase = await tester.startGesture(
      const Offset(200, 250),
      kind: PointerDeviceKind.stylus,
      buttons: kStylusContact | kPrimaryStylusButton,
    );
    await sideErase.moveBy(const Offset(10, 10));
    await sideErase.up();
    await tester.pump();

    expect(committedStroke, isNull);
    expect(erasedPos, isNotNull);
    expect(erasedPos!.dx, closeTo(0.5, 0.05));
    expect(erasedPos!.dy, closeTo(0.5, 0.05));
  });

  testWidgets('sticky note stays aligned at normalized coordinates across container sizes',
      (tester) async {
    const note = StickyNote(
      id: 'n1',
      bookId: 'b1',
      pageNumber: 1,
      anchorAnnotationId: null,
      relX: 0.5,
      relY: 0.25,
      colorHex: '#FFF3A8',
      content: 'Nota de teste',
      createdAt: 1,
      updatedAt: 1,
      deletedAt: null,
    );

    Widget buildWithSize(double w, double h) => MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: w,
                height: h,
                child: StickyNoteOverlay(
                  notes: const [note],
                  onUpdateContent: (_, __) async {},
                  onUpdatePosition: (_, __, ___) async {},
                  onDeleteNote: (_) async {},
                ),
              ),
            ),
          ),
        );

    await tester.pumpWidget(buildWithSize(200, 200));
    final pinFinder = find.byKey(const ValueKey('sticky-pin-n1'));
    final pos1 = tester.getTopLeft(pinFinder);
    expect(pos1.dx, closeTo(100, 1));
    expect(pos1.dy, closeTo(50, 1));

    await tester.pumpWidget(buildWithSize(600, 500));
    final pos2 = tester.getTopLeft(pinFinder);
    expect(pos2.dx, closeTo(300, 1));
    expect(pos2.dy, closeTo(125, 1));
  });
}

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/tables.dart';
import '../domain/ink_stroke.dart';
import '../domain/stroke_mode_classifier.dart';
import '../domain/text_line_index.dart';

/// Live stroke state notified at pointer-sampling frequency without rebuilding widgets.
class _LiveStrokeNotifier extends ChangeNotifier {
  StrokeMode? activeMode;
  bool erasing = false;
  List<InkPoint> points = [];
  List<Rect> previewHighlightRects = [];
  String colorHex = '#1E293B';
  String highlightColorHex = '#FFE066';
  double baseWidth = 2.6;
  Offset? eraserNormalizedPos;

  void reset() {
    activeMode = null;
    erasing = false;
    points = [];
    previewHighlightRects = [];
    eraserNormalizedPos = null;
    notifyListeners();
  }

  void notify() => notifyListeners();
}

/// Hybrid S Pen vector & magnetic-highlight canvas layer positioned directly over
/// the exact [AspectRatio] page box.
///
/// Features:
/// - **Palm rejection**: rejects `PointerDeviceKind.touch` when [stylusOnlyMode]
///   is `true`, allowing finger pinch/pan/page-swipe to pass through untouched.
/// - **S Pen side-button erase**: holding `kPrimaryStylusButton` (`0x02`) or
///   using `PointerDeviceKind.invertedStylus` turns that stroke into an eraser.
/// - **RepaintBoundary separation**: committed annotations and live active
///   ink reside in independent `RepaintBoundary` layers.
/// - **Normalized coordinates**: all points, highlight rects, and hit boxes are
///   stored in `[0, 1] × [0, 1]` page space so annotations stay aligned at any
///   zoom scale or orientation.
class AnnotationCanvasLayer extends StatefulWidget {
  const AnnotationCanvasLayer({
    super.key,
    required this.pageWidthPt,
    required this.pageHeightPt,
    required this.lineIndex,
    required this.toolMode,
    required this.stylusOnlyMode,
    required this.inkColorHex,
    required this.highlightColorHex,
    required this.strokeWidth,
    required this.zoomScale,
    required this.committedAnnotations,
    required this.onCommitInkStroke,
    required this.onCommitMagneticHighlight,
    required this.onEraseAtNormalized,
    required this.onCreateStickyNoteAtNormalized,
    this.onActiveDrawingChanged,
  });

  final double pageWidthPt;
  final double pageHeightPt;
  final TextLineIndex? lineIndex;
  final AnnotationToolMode toolMode;
  final bool stylusOnlyMode;
  final String inkColorHex;
  final String highlightColorHex;
  final double strokeWidth;
  final double zoomScale;
  final List<Annotation> committedAnnotations;
  final Future<void> Function(InkStroke stroke) onCommitInkStroke;
  final Future<void> Function(MagneticHighlightGeometry highlight)
      onCommitMagneticHighlight;
  final Future<void> Function(Offset normalizedPoint, double normalizedRadius)
      onEraseAtNormalized;
  final Future<void> Function(Offset normalizedPoint)
      onCreateStickyNoteAtNormalized;
  final ValueChanged<bool>? onActiveDrawingChanged;

  @override
  State<AnnotationCanvasLayer> createState() => _AnnotationCanvasLayerState();
}

class _AnnotationCanvasLayerState extends State<AnnotationCanvasLayer> {
  final _liveNotifier = _LiveStrokeNotifier();
  final List<TextPoint> _rawPdfPoints = [];
  int? _activePointerId;
  bool _notifiedDrawing = false;

  @override
  void dispose() {
    _liveNotifier.dispose();
    super.dispose();
  }

  Size get _pdfPageSize => Size(
        widget.pageWidthPt > 0 ? widget.pageWidthPt : 612.0,
        widget.pageHeightPt > 0 ? widget.pageHeightPt : 792.0,
      );

  bool _shouldAcceptPointer(PointerDownEvent event) {
    if (widget.toolMode == AnnotationToolMode.navigate) return false;
    if (widget.stylusOnlyMode) {
      return StrokeModeClassifier.isStylusDevice(event.kind.name);
    }
    return true;
  }

  Offset _toNormalized(Offset localPos, Size boxSize) {
    if (boxSize.width <= 0 || boxSize.height <= 0) return Offset.zero;
    return Offset(
      (localPos.dx / boxSize.width).clamp(0.0, 1.0),
      (localPos.dy / boxSize.height).clamp(0.0, 1.0),
    );
  }

  double _normalizePressure(PointerEvent event) {
    if (event.kind == PointerDeviceKind.mouse ||
        event.kind == PointerDeviceKind.touch) {
      return 0.65;
    }
    final span = event.pressureMax - event.pressureMin;
    if (span <= 0) return 0.7;
    return ((event.pressure - event.pressureMin) / span).clamp(0.05, 1.0);
  }

  void _setDrawingState(bool drawing) {
    if (_notifiedDrawing != drawing) {
      _notifiedDrawing = drawing;
      widget.onActiveDrawingChanged?.call(drawing);
    }
  }

  void _handlePointerDown(PointerDownEvent event, Size boxSize) {
    if (_activePointerId != null) return;
    _activePointerId = event.pointer;
    _setDrawingState(true);

    final norm = _toNormalized(event.localPosition, boxSize);
    final isSideErase = StrokeModeClassifier.isSideStylusButton(
      event.buttons,
      kindName: event.kind.name,
    );

    if (widget.toolMode == AnnotationToolMode.stickyNote && !isSideErase) {
      _activePointerId = null;
      _setDrawingState(false);
      unawaited(widget.onCreateStickyNoteAtNormalized(norm));
      return;
    }

    if (widget.toolMode == AnnotationToolMode.eraser || isSideErase) {
      _liveNotifier
        ..erasing = true
        ..eraserNormalizedPos = norm
        ..notify();
      unawaited(widget.onEraseAtNormalized(norm, 0.025));
      return;
    }

    final pdfPt = StrokeModeClassifier.normalizedToPdf(norm, _pdfPageSize);
    final index = widget.lineIndex;
    final mode = index != null
        ? StrokeModeClassifier(lineIndex: index)
            .classify(pdfPt, zoomScale: widget.zoomScale)
        : StrokeMode.freeInk;

    _rawPdfPoints
      ..clear()
      ..add(pdfPt);

    _liveNotifier
      ..erasing = false
      ..activeMode = mode
      ..colorHex = widget.inkColorHex
      ..highlightColorHex = widget.highlightColorHex
      ..baseWidth = widget.strokeWidth
      ..points = [
        InkPoint(
          offset: norm,
          pressure: _normalizePressure(event),
          timestamp: DateTime.now().millisecondsSinceEpoch,
        ),
      ]
      ..previewHighlightRects = _computePreviewHighlightRects()
      ..notify();
  }

  void _handlePointerMove(PointerMoveEvent event, Size boxSize) {
    if (event.pointer != _activePointerId) return;
    final norm = _toNormalized(event.localPosition, boxSize);

    if (_liveNotifier.erasing) {
      _liveNotifier
        ..eraserNormalizedPos = norm
        ..notify();
      unawaited(widget.onEraseAtNormalized(norm, 0.025));
      return;
    }

    final pdfPt = StrokeModeClassifier.normalizedToPdf(norm, _pdfPageSize);
    _rawPdfPoints.add(pdfPt);

    _liveNotifier.points.add(
      InkPoint(
        offset: norm,
        pressure: _normalizePressure(event),
        timestamp: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    if (_liveNotifier.activeMode == StrokeMode.magneticHighlight) {
      _liveNotifier.previewHighlightRects = _computePreviewHighlightRects();
    }
    _liveNotifier.notify();
  }

  void _handlePointerUpOrCancel(PointerEvent event, {required bool cancelled}) {
    if (event.pointer != _activePointerId) return;
    _activePointerId = null;
    _setDrawingState(false);

    if (cancelled || _liveNotifier.erasing) {
      _rawPdfPoints.clear();
      _liveNotifier.reset();
      return;
    }

    final mode = _liveNotifier.activeMode;
    final capturedPoints = List<InkPoint>.from(_liveNotifier.points);
    final capturedPdfPoints = List<TextPoint>.from(_rawPdfPoints);
    _rawPdfPoints.clear();
    _liveNotifier.reset();

    if (mode == StrokeMode.magneticHighlight && widget.lineIndex != null) {
      final classifier = StrokeModeClassifier(lineIndex: widget.lineIndex!);
      final tol = classifier.effectiveToleranceForZoom(widget.zoomScale);
      final snapped =
          widget.lineIndex!.snapHighlight(capturedPdfPoints, tolerance: tol);
      if (snapped != null && snapped.rects.isNotEmpty) {
        final normRects = snapped.rects
            .map(
              (r) => r.toNormalized(_pdfPageSize.width, _pdfPageSize.height),
            )
            .toList(growable: false);
        unawaited(
          widget.onCommitMagneticHighlight(
            MagneticHighlightGeometry(
              normalizedRects: normRects,
              colorHex: widget.highlightColorHex,
              extractedText: snapped.extractedText,
            ),
          ),
        );
        return;
      }
    }

    if (capturedPoints.isNotEmpty) {
      unawaited(
        widget.onCommitInkStroke(
          InkStroke(
            points: capturedPoints,
            colorHex: widget.inkColorHex,
            baseWidth: widget.strokeWidth,
          ),
        ),
      );
    }
  }

  List<Rect> _computePreviewHighlightRects() {
    final index = widget.lineIndex;
    if (index == null || _rawPdfPoints.isEmpty) return const [];
    final tol = StrokeModeClassifier(lineIndex: index)
        .effectiveToleranceForZoom(widget.zoomScale);
    final snapped = index.snapHighlight(_rawPdfPoints, tolerance: tol);
    if (snapped == null) return const [];
    return snapped.rects
        .map((r) => r.toNormalized(_pdfPageSize.width, _pdfPageSize.height))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxSize = constraints.biggest;
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: _CommittedAnnotationsPainter(
                  annotations: widget.committedAnnotations,
                ),
                isComplex: true,
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                painter: _ActiveStrokePainter(live: _liveNotifier),
                willChange: true,
              ),
            ),
            Positioned.fill(
              child: RawGestureDetector(
                behavior: widget.toolMode == AnnotationToolMode.navigate
                    ? HitTestBehavior.translucent
                    : HitTestBehavior.opaque,
                gestures: <Type, GestureRecognizerFactory>{
                  _StylusInkGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                          _StylusInkGestureRecognizer>(
                    () => _StylusInkGestureRecognizer(
                      shouldAccept: _shouldAcceptPointer,
                      onDown: (e) => _handlePointerDown(e, boxSize),
                      onMove: (e) => _handlePointerMove(e, boxSize),
                      onUp: (e) =>
                          _handlePointerUpOrCancel(e, cancelled: false),
                      onCancel: (e) =>
                          _handlePointerUpOrCancel(e, cancelled: true),
                    ),
                    (_StylusInkGestureRecognizer instance) {
                      instance
                        ..shouldAccept = _shouldAcceptPointer
                        ..onDown = ((e) => _handlePointerDown(e, boxSize))
                        ..onMove = ((e) => _handlePointerMove(e, boxSize))
                        ..onUp = ((e) =>
                            _handlePointerUpOrCancel(e, cancelled: false))
                        ..onCancel = ((e) =>
                            _handlePointerUpOrCancel(e, cancelled: true));
                    },
                  ),
                },
                child: const SizedBox.expand(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StylusInkGestureRecognizer extends OneSequenceGestureRecognizer {
  _StylusInkGestureRecognizer({
    required this.shouldAccept,
    required this.onDown,
    required this.onMove,
    required this.onUp,
    required this.onCancel,
  }) : super(allowedButtonsFilter: (buttons) => buttons != 0);

  bool Function(PointerDownEvent event) shouldAccept;
  void Function(PointerDownEvent event) onDown;
  void Function(PointerMoveEvent event) onMove;
  void Function(PointerUpEvent event) onUp;
  void Function(PointerCancelEvent event) onCancel;

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    if (!shouldAccept(event)) return false;
    return super.isPointerAllowed(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
    onDown(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      onMove(event);
    } else if (event is PointerUpEvent) {
      stopTrackingPointer(event.pointer);
      onUp(event);
    } else if (event is PointerCancelEvent) {
      stopTrackingPointer(event.pointer);
      onCancel(event);
    }
  }

  @override
  String get debugDescription => 'StylusInkGestureRecognizer';

  @override
  void didStopTrackingLastPointer(int pointer) {}
}

class _CommittedAnnotationsPainter extends CustomPainter {
  const _CommittedAnnotationsPainter({required this.annotations});

  final List<Annotation> annotations;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    for (final ann in annotations) {
      if (ann.kind == AnnotationKind.magneticHighlight.storageValue) {
        final highlight =
            MagneticHighlightGeometry.fromGeometryJson(ann.geometryJson);
        final paint = Paint()
          ..color = parseAnnotationHexColor(highlight.colorHex)
              .withValues(alpha: highlight.opacity)
          ..style = PaintingStyle.fill;
        for (final normRect in highlight.normalizedRects) {
          final r = Rect.fromLTRB(
            normRect.left * size.width,
            normRect.top * size.height,
            normRect.right * size.width,
            normRect.bottom * size.height,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(r, const Radius.circular(2.5)),
            paint,
          );
        }
      } else {
        final stroke = InkStroke.fromGeometryJson(ann.geometryJson);
        _paintVariablePressureStroke(canvas, size, stroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CommittedAnnotationsPainter oldDelegate) {
    return oldDelegate.annotations != annotations;
  }
}

class _ActiveStrokePainter extends CustomPainter {
  _ActiveStrokePainter({required this.live}) : super(repaint: live);

  final _LiveStrokeNotifier live;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (live.erasing && live.eraserNormalizedPos != null) {
      final center = Offset(
        live.eraserNormalizedPos!.dx * size.width,
        live.eraserNormalizedPos!.dy * size.height,
      );
      final paint = Paint()
        ..color = Colors.redAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, size.shortestSide * 0.025, paint);
      return;
    }

    if (live.activeMode == StrokeMode.magneticHighlight &&
        live.previewHighlightRects.isNotEmpty) {
      final paint = Paint()
        ..color = parseAnnotationHexColor(live.highlightColorHex)
            .withValues(alpha: 0.36)
        ..style = PaintingStyle.fill;
      for (final normRect in live.previewHighlightRects) {
        final r = Rect.fromLTRB(
          normRect.left * size.width,
          normRect.top * size.height,
          normRect.right * size.width,
          normRect.bottom * size.height,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(2.5)),
          paint,
        );
      }
      return;
    }

    if (live.points.isNotEmpty) {
      _paintVariablePressureStroke(
        canvas,
        size,
        InkStroke(
          points: live.points,
          colorHex: live.colorHex,
          baseWidth: live.baseWidth,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ActiveStrokePainter oldDelegate) =>
      oldDelegate.live != live;
}

void _paintVariablePressureStroke(Canvas canvas, Size size, InkStroke stroke) {
  if (stroke.points.isEmpty) return;
  final baseColor = parseAnnotationHexColor(stroke.colorHex)
      .withValues(alpha: stroke.opacity);
  final paint = Paint()
    ..color = baseColor
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  final pts = stroke.points;
  if (pts.length == 1) {
    final p = Offset(
      pts.first.offset.dx * size.width,
      pts.first.offset.dy * size.height,
    );
    final r = InkStroke.widthForPressure(stroke.baseWidth, pts.first.pressure) / 2;
    canvas.drawCircle(p, r, paint..style = PaintingStyle.fill);
    return;
  }

  var prevMid = Offset(
    pts.first.offset.dx * size.width,
    pts.first.offset.dy * size.height,
  );

  for (var i = 0; i < pts.length - 1; i++) {
    final p0 = Offset(pts[i].offset.dx * size.width, pts[i].offset.dy * size.height);
    final p1 = Offset(
      pts[i + 1].offset.dx * size.width,
      pts[i + 1].offset.dy * size.height,
    );
    final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
    final avgPressure = (pts[i].pressure + pts[i + 1].pressure) / 2;
    paint.strokeWidth = InkStroke.widthForPressure(stroke.baseWidth, avgPressure);

    final segment = Path()
      ..moveTo(prevMid.dx, prevMid.dy)
      ..quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    canvas.drawPath(segment, paint);
    prevMid = mid;
  }

  final lastPt = Offset(
    pts.last.offset.dx * size.width,
    pts.last.offset.dy * size.height,
  );
  paint.strokeWidth =
      InkStroke.widthForPressure(stroke.baseWidth, pts.last.pressure);
  canvas.drawLine(prevMid, lastPt, paint);
}

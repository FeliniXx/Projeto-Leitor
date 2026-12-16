import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../domain/page_fold_geometry.dart';

/// Signature for building a reader spread inside [PageCurlViewport].
typedef PageCurlSpreadBuilder = Widget Function(
  BuildContext context,
  int spreadIndex,
);

/// Controller allowing external tap zones, bottom-bar arrows, or layout changes
/// to trigger animated page turns or jump cleanly inside [PageCurlViewport].
class PageCurlController {
  void Function(int delta)? _animateTurnBy;
  void Function(int spreadIndex)? _jumpToSpread;

  bool get isAttached => _animateTurnBy != null;

  /// Triggers an animated forward (`delta > 0`) or backward (`delta < 0`) turn.
  void animateTurnBy(int delta) {
    _animateTurnBy?.call(delta);
  }

  /// Cancels any active turn and jumps directly to [spreadIndex].
  void jumpToSpread(int spreadIndex) {
    _jumpToSpread?.call(spreadIndex);
  }

  void _attach({
    required void Function(int delta) onAnimateTurnBy,
    required void Function(int spreadIndex) onJumpToSpread,
  }) {
    _animateTurnBy = onAnimateTurnBy;
    _jumpToSpread = onJumpToSpread;
  }

  void _detach() {
    _animateTurnBy = null;
    _jumpToSpread = null;
  }
}

/// Page turn of a printed book: the sheet, hinged at the spine, is lifted by a
/// corner and folds flat over itself (see [PageFoldGeometry]).
///
/// In a double-page spread only the outer sheet turns and its back carries the
/// next left page, which lands in place. A single page shows its paper back.
/// The fold follows the finger and finishes by itself on release.
class PageCurlViewport extends StatefulWidget {
  const PageCurlViewport({
    super.key,
    required this.spreadCount,
    required this.currentSpread,
    required this.isDoublePage,
    required this.blockSwipe,
    required this.curlBackColor,
    this.shadowColor = Colors.black,
    this.controller,
    required this.itemBuilder,
    required this.onSpreadChanged,
  });

  final int spreadCount;
  final int currentSpread;
  final bool isDoublePage;
  final bool blockSwipe;

  /// Paper color of a single page's back.
  final Color curlBackColor;

  /// Color of the faint crease shade and flap edge.
  final Color shadowColor;
  final PageCurlController? controller;
  final PageCurlSpreadBuilder itemBuilder;
  final ValueChanged<int> onSpreadChanged;

  @override
  State<PageCurlViewport> createState() => _PageCurlViewportState();
}

class _PageCurlViewportState extends State<PageCurlViewport>
    with SingleTickerProviderStateMixin {
  static const _tapTurnDuration = Duration(milliseconds: 650);

  late final AnimationController _animController;
  Animation<double>? _anim;

  late int _activeSpread;
  int? _turningDirection; // 1 = forward (next), -1 = backward (previous)
  double _progress = 0.0; // 0..1 across the turn, in its direction
  bool _fromTopCorner = false;
  double _dragOffsetY = 0.0;
  double _releaseOffsetY = 0.0;
  double _dragWidth = 1.0;
  double _accumulatedDx = 0.0;
  bool _pendingCommit = false;

  int get _maxSpread => math.max(0, widget.spreadCount - 1);

  @override
  void initState() {
    super.initState();
    _activeSpread = widget.currentSpread.clamp(0, _maxSpread);
    _animController = AnimationController(vsync: this)
      ..addListener(_onAnimationTick)
      ..addStatusListener(_onAnimationStatus);

    widget.controller?._attach(
      onAnimateTurnBy: _handleAnimateTurnBy,
      onJumpToSpread: _handleJumpToSpread,
    );
  }

  @override
  void didUpdateWidget(covariant PageCurlViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(
        onAnimateTurnBy: _handleAnimateTurnBy,
        onJumpToSpread: _handleJumpToSpread,
      );
    }

    final clampedCurrent = widget.currentSpread.clamp(0, _maxSpread);
    _activeSpread = _activeSpread.clamp(0, _maxSpread);

    if (oldWidget.currentSpread != widget.currentSpread &&
        clampedCurrent != _activeSpread &&
        _turningDirection == null) {
      _activeSpread = clampedCurrent;
    }

    if (widget.blockSwipe &&
        _turningDirection != null &&
        !_animController.isAnimating) {
      _cancelActiveTurn();
    }
  }

  @override
  void dispose() {
    widget.controller?._detach();
    _animController.dispose();
    super.dispose();
  }

  void _resetTurn() {
    _turningDirection = null;
    _progress = 0.0;
    _pendingCommit = false;
    _dragOffsetY = 0.0;
    _releaseOffsetY = 0.0;
  }

  void _handleJumpToSpread(int spreadIndex) {
    final clamped = spreadIndex.clamp(0, _maxSpread);
    _animController.stop();
    setState(() {
      _resetTurn();
      _activeSpread = clamped;
    });
  }

  void _handleAnimateTurnBy(int delta) {
    if (widget.spreadCount <= 1 || delta == 0) return;

    if (_turningDirection != null) {
      if (_pendingCommit) {
        final committed =
            (_activeSpread + _turningDirection!).clamp(0, _maxSpread);
        _activeSpread = committed;
        widget.onSpreadChanged(committed);
      }
      _animController.stop();
      _resetTurn();
    }

    final dir = delta > 0 ? 1 : -1;
    final target = _activeSpread + dir;
    if (target < 0 || target > _maxSpread) return;

    setState(() {
      _turningDirection = dir;
      _progress = 0.0;
      _fromTopCorner = false;
      _pendingCommit = true;
    });
    _animateProgressTo(
      1.0,
      duration: _tapTurnDuration,
      curve: Curves.easeInOutCubic,
    );
  }

  void _onAnimationTick() {
    final anim = _anim;
    if (!mounted || anim == null || _turningDirection == null) return;
    setState(() {
      _progress = anim.value.clamp(0.0, 1.0);
      // The finger's vertical pull fades out as the page settles.
      _dragOffsetY = _releaseOffsetY * (1 - _animController.value);
    });
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _turningDirection == null) {
      return;
    }
    final dir = _turningDirection!;
    final shouldCommit = _pendingCommit;
    final target = (_activeSpread + dir).clamp(0, _maxSpread);

    setState(() {
      _resetTurn();
      if (shouldCommit) {
        _activeSpread = target;
      }
    });

    if (shouldCommit) {
      widget.onSpreadChanged(target);
    }
  }

  void _animateProgressTo(
    double target, {
    required Duration duration,
    Curve curve = Curves.easeOutCubic,
  }) {
    _animController.stop();
    _animController.duration = duration;
    _releaseOffsetY = _dragOffsetY;
    _anim = Tween<double>(begin: _progress, end: target).animate(
      CurvedAnimation(parent: _animController, curve: curve),
    );
    _animController
      ..value = 0.0
      ..forward();
  }

  void _cancelActiveTurn() {
    _animController.stop();
    setState(_resetTurn);
  }

  void _onHorizontalDragStart(DragStartDetails details, BoxConstraints box) {
    if (widget.blockSwipe || widget.spreadCount <= 1) return;
    _animController.stop();
    _dragWidth = box.maxWidth > 0 ? box.maxWidth : 1.0;
    final height = box.maxHeight > 0 ? box.maxHeight : 1.0;
    _accumulatedDx = 0.0;
    _dragOffsetY = 0.0;
    _pendingCommit = false;
    // The sheet is lifted by the corner nearest to the finger.
    _fromTopCorner = details.localPosition.dy < height / 2;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details, BoxConstraints box) {
    if (widget.blockSwipe || widget.spreadCount <= 1) return;
    _dragWidth = box.maxWidth > 0 ? box.maxWidth : 1.0;
    _accumulatedDx += details.delta.dx;
    _dragOffsetY += details.delta.dy;

    if (_turningDirection == null) {
      if (_accumulatedDx < -4.0 && _activeSpread < _maxSpread) {
        setState(() {
          _turningDirection = 1;
          _progress = (-_accumulatedDx / _dragWidth).clamp(0.0, 1.0);
        });
      } else if (_accumulatedDx > 4.0 && _activeSpread > 0) {
        setState(() {
          _turningDirection = -1;
          _progress = (_accumulatedDx / _dragWidth).clamp(0.0, 1.0);
        });
      }
      return;
    }

    final rawProgress = _turningDirection == 1
        ? -_accumulatedDx / _dragWidth
        : _accumulatedDx / _dragWidth;
    setState(() {
      _progress = rawProgress.clamp(0.0, 1.0);
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final dir = _turningDirection;
    if (dir == null) return;

    final vx = details.velocity.pixelsPerSecond.dx;
    final flingMatchesDir =
        (dir == 1 && vx < -360.0) || (dir == -1 && vx > 360.0);
    final commit = _progress >= 0.28 || flingMatchesDir;

    _pendingCommit = commit;
    final target = commit ? 1.0 : 0.0;
    final remaining = (target - _progress).abs().clamp(0.15, 1.0);
    final ms = (220 + remaining * 420).round();
    _animateProgressTo(target, duration: Duration(milliseconds: ms));
  }

  Widget _spread(int index, String role) {
    return IgnorePointer(
      child: KeyedSubtree(
        key: ValueKey('$role-$index'),
        child: widget.itemBuilder(context, index),
      ),
    );
  }

  Widget _buildTurn(BoxConstraints constraints, int dir) {
    // A backward turn is the forward fold of the previous sheet, played back.
    final frontSpread = dir == 1 ? _activeSpread : _activeSpread - 1;
    final underSpread = dir == 1 ? _activeSpread + 1 : _activeSpread;
    final turn = dir == 1 ? _progress : 1.0 - _progress;
    final size = constraints.biggest;
    final fold = PageFoldGeometry(
      size: size,
      isDoublePage: widget.isDoublePage,
      turn: turn,
      fromTopCorner: _fromTopCorner,
      dragOffsetY: _dragOffsetY,
    );

    final m = fold.flapContentTransform;
    final flapTransform = Matrix4.identity()
      ..setEntry(0, 0, m[0])
      ..setEntry(1, 0, m[1])
      ..setEntry(0, 1, m[2])
      ..setEntry(1, 1, m[3])
      ..setEntry(0, 3, m[4])
      ..setEntry(1, 3, m[5]);

    final frontRegions = [
      if (widget.isDoublePage)
        _rectPolygon(Rect.fromLTWH(0, 0, size.width / 2, size.height)),
      fold.flatPart,
    ];

    final Widget flapContent = widget.isDoublePage
        ? _spread(underSpread, 'flap')
        : Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: widget.curlBackColor),
              // Thin paper: the page shows faintly through its back.
              Opacity(opacity: 0.08, child: _spread(frontSpread, 'flap')),
            ],
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        _spread(underSpread, 'spread'),
        ClipPath(
          clipper: _PolygonsClipper(frontRegions),
          child: _spread(frontSpread, 'spread'),
        ),
        if (fold.isFolded) ...[
          IgnorePointer(
            child: CustomPaint(
              painter: _CreaseShadePainter(fold, widget.shadowColor),
            ),
          ),
          ClipPath(
            key: const ValueKey('page-fold-flap'),
            clipper: _PolygonsClipper([fold.flap]),
            child: Transform(transform: flapTransform, child: flapContent),
          ),
          IgnorePointer(
            child: CustomPaint(
              painter: _FlapEdgePainter(fold.flap, widget.shadowColor),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.spreadCount <= 0) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final dir = _turningDirection;

        final Widget content;
        if (dir == null) {
          content = Stack(
            fit: StackFit.expand,
            children: [
              // Next spread kept built underneath so the turn starts instantly.
              if (_activeSpread + 1 < widget.spreadCount)
                ExcludeSemantics(child: _spread(_activeSpread + 1, 'spread')),
              KeyedSubtree(
                key: ValueKey('spread-$_activeSpread'),
                child: widget.itemBuilder(context, _activeSpread),
              ),
            ],
          );
        } else {
          content = _buildTurn(constraints, dir);
        }

        final canSwipe = !widget.blockSwipe && widget.spreadCount > 1;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart:
              canSwipe ? (d) => _onHorizontalDragStart(d, constraints) : null,
          onHorizontalDragUpdate:
              canSwipe ? (d) => _onHorizontalDragUpdate(d, constraints) : null,
          onHorizontalDragEnd: canSwipe ? _onHorizontalDragEnd : null,
          onHorizontalDragCancel: dir == null ? null : _cancelActiveTurn,
          child: content,
        );
      },
    );
  }
}

List<Offset> _rectPolygon(Rect r) =>
    [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];

Path _polygonPath(List<Offset> points) {
  final path = Path();
  if (points.length < 3) return path;
  path.addPolygon(points, true);
  return path;
}

class _PolygonsClipper extends CustomClipper<Path> {
  const _PolygonsClipper(this.polygons);

  final List<List<Offset>> polygons;

  @override
  Path getClip(Size size) {
    final path = Path();
    for (final polygon in polygons) {
      path.addPath(_polygonPath(polygon), Offset.zero);
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _PolygonsClipper oldClipper) => true;
}

/// Barely visible shade on the uncovered page along the crease, so a white
/// fold still reads against white paper.
class _CreaseShadePainter extends CustomPainter {
  const _CreaseShadePainter(this.fold, this.color);

  final PageFoldGeometry fold;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final crease = fold.crease;
    final uncovered = fold.uncoveredPart;
    if (crease.length < 2 || uncovered.length < 3) return;
    const width = 14.0;
    final start = crease.first;
    final shade = Paint()
      ..shader = ui.Gradient.linear(
        start,
        start + fold.normal * width,
        [color.withValues(alpha: 0.10), color.withValues(alpha: 0)],
      );
    canvas.drawPath(_polygonPath(uncovered), shade);
  }

  @override
  bool shouldRepaint(covariant _CreaseShadePainter oldDelegate) => true;
}

/// Hairline around the folded flap.
class _FlapEdgePainter extends CustomPainter {
  const _FlapEdgePainter(this.flap, this.color);

  final List<Offset> flap;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (flap.length < 3) return;
    canvas.drawPath(
      _polygonPath(flap),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.12),
    );
  }

  @override
  bool shouldRepaint(covariant _FlapEdgePainter oldDelegate) => true;
}

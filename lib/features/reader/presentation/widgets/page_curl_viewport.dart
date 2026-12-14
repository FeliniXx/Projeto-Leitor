import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Signature for building a reader spread inside [PageCurlViewport].
typedef PageCurlSpreadBuilder = Widget Function(
  BuildContext context,
  int spreadIndex,
);

/// Controller allowing external tap zones, bottom-bar arrows, or layout changes
/// to trigger animated 3D page curls or jump cleanly inside [PageCurlViewport].
class PageCurlController {
  void Function(int delta)? _animateTurnBy;
  void Function(int spreadIndex)? _jumpToSpread;

  bool get isAttached => _animateTurnBy != null;

  /// Triggers an animated forward (`delta > 0`) or backward (`delta < 0`) curl.
  void animateTurnBy(int delta) {
    _animateTurnBy?.call(delta);
  }

  /// Cancels any active curl and jumps directly to [spreadIndex].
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

/// Interactive 3D page-curl viewport matching physical paper turn physics:
/// supports finger drag & fling gestures, angled fold creases, curled cylinder
/// highlights, faint mirrored back-page bleed-through, cast shadows, and
/// landscape double-page spreads without relying on custom GLSL shaders.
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
  final Color curlBackColor;
  final Color shadowColor;
  final PageCurlController? controller;
  final PageCurlSpreadBuilder itemBuilder;
  final ValueChanged<int> onSpreadChanged;

  @override
  State<PageCurlViewport> createState() => _PageCurlViewportState();
}

class _PageCurlViewportState extends State<PageCurlViewport>
    with SingleTickerProviderStateMixin {
  final GlobalKey _frontBoundaryKey = GlobalKey();
  late final AnimationController _animController;
  Animation<double>? _anim;

  late int _activeSpread;
  int? _turningDirection; // 1 = forward (next), -1 = backward (previous)
  double _progress = 0.0; // 0..1 across turn
  double _touchYRatio = 0.62;
  double _dragWidth = 1.0;
  double _accumulatedDx = 0.0;
  bool _pendingCommit = false;
  ui.Image? _backsideSnapshot;

  int get _maxSpread => math.max(0, widget.spreadCount - 1);

  @override
  void initState() {
    super.initState();
    _activeSpread = widget.currentSpread.clamp(0, _maxSpread);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )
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

    if (widget.blockSwipe && _turningDirection != null && !_animController.isAnimating) {
      _cancelActiveTurn();
    }
  }

  @override
  void dispose() {
    widget.controller?._detach();
    _disposeSnapshot();
    _animController.dispose();
    super.dispose();
  }

  void _disposeSnapshot() {
    _backsideSnapshot?.dispose();
    _backsideSnapshot = null;
  }

  void _captureBacksideSnapshot() {
    final ro = _frontBoundaryKey.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary || !ro.hasSize || ro.debugNeedsPaint) {
      return;
    }
    unawaited(
      Future<void>(() async {
        try {
          final img = await ro.toImage(pixelRatio: 0.45);
          if (!mounted || _turningDirection == null) {
            img.dispose();
            return;
          }
          setState(() {
            _disposeSnapshot();
            _backsideSnapshot = img;
          });
        } catch (_) {
          // Non-fatal fallback: curl flap renders with clean paper texture.
        }
      }),
    );
  }

  void _handleJumpToSpread(int spreadIndex) {
    final clamped = spreadIndex.clamp(0, _maxSpread);
    _animController.stop();
    _disposeSnapshot();
    setState(() {
      _turningDirection = null;
      _progress = 0.0;
      _pendingCommit = false;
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
      _disposeSnapshot();
      _turningDirection = null;
      _progress = 0.0;
      _pendingCommit = false;
    }

    final dir = delta > 0 ? 1 : -1;
    final target = _activeSpread + dir;
    if (target < 0 || target > _maxSpread) return;

    if (dir == 1) {
      _captureBacksideSnapshot();
    } else {
      _disposeSnapshot();
    }

    setState(() {
      _turningDirection = dir;
      _progress = 0.0;
      _touchYRatio = 0.62;
      _pendingCommit = true;
    });
    _animateProgressTo(
      1.0,
      duration: const Duration(milliseconds: 360),
    );
  }

  void _onAnimationTick() {
    final anim = _anim;
    if (!mounted || anim == null || _turningDirection == null) return;
    setState(() {
      _progress = anim.value.clamp(0.0, 1.0);
    });
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _turningDirection == null) {
      return;
    }
    final dir = _turningDirection!;
    final shouldCommit = _pendingCommit;
    final target = (_activeSpread + dir).clamp(0, _maxSpread);

    _disposeSnapshot();
    setState(() {
      _turningDirection = null;
      _progress = 0.0;
      _pendingCommit = false;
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
  }) {
    _animController.stop();
    _animController.duration = duration;
    _anim = Tween<double>(begin: _progress, end: target).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController
      ..value = 0.0
      ..forward();
  }

  void _cancelActiveTurn() {
    _animController.stop();
    _disposeSnapshot();
    setState(() {
      _turningDirection = null;
      _progress = 0.0;
      _pendingCommit = false;
    });
  }

  void _onHorizontalDragStart(DragStartDetails details, BoxConstraints box) {
    if (widget.blockSwipe || widget.spreadCount <= 1) return;
    _animController.stop();
    _dragWidth = box.maxWidth > 0 ? box.maxWidth : 1.0;
    final height = box.maxHeight > 0 ? box.maxHeight : 1.0;
    _accumulatedDx = 0.0;
    _pendingCommit = false;
    _touchYRatio = (details.localPosition.dy / height).clamp(0.15, 0.85);
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details, BoxConstraints box) {
    if (widget.blockSwipe || widget.spreadCount <= 1) return;
    _dragWidth = box.maxWidth > 0 ? box.maxWidth : 1.0;
    final height = box.maxHeight > 0 ? box.maxHeight : 1.0;
    _accumulatedDx += details.delta.dx;
    _touchYRatio = (details.localPosition.dy / height).clamp(0.15, 0.85);

    if (_turningDirection == null) {
      if (_accumulatedDx < -4.0 && _activeSpread < _maxSpread) {
        _captureBacksideSnapshot();
        setState(() {
          _turningDirection = 1;
          _progress = (-_accumulatedDx / _dragWidth).clamp(0.0, 1.0);
        });
      } else if (_accumulatedDx > 4.0 && _activeSpread > 0) {
        _disposeSnapshot();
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
    final ms = (160 + remaining * 180).round();
    _animateProgressTo(target, duration: Duration(milliseconds: ms));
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
              if (_activeSpread + 1 < widget.spreadCount)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: KeyedSubtree(
                        key: ValueKey('spread-${_activeSpread + 1}'),
                        child: widget.itemBuilder(context, _activeSpread + 1),
                      ),
                    ),
                  ),
                ),
              RepaintBoundary(
                key: _frontBoundaryKey,
                child: KeyedSubtree(
                  key: ValueKey('spread-$_activeSpread'),
                  child: widget.itemBuilder(context, _activeSpread),
                ),
              ),
            ],
          );
        } else {
          final topSpread = dir == 1 ? _activeSpread : _activeSpread - 1;
          final underSpread = dir == 1 ? _activeSpread + 1 : _activeSpread;
          final foldRatio =
              dir == 1 ? (1.0 - _progress).clamp(0.0, 1.0) : _progress.clamp(0.0, 1.0);

          content = Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: KeyedSubtree(
                  key: ValueKey('spread-$underSpread'),
                  child: widget.itemBuilder(context, underSpread),
                ),
              ),
              IgnorePointer(
                child: ClipPath(
                  clipper: _PageCurlFrontClipper(
                    foldRatio: foldRatio,
                    touchYRatio: _touchYRatio,
                  ),
                  child: KeyedSubtree(
                    key: ValueKey('spread-$topSpread'),
                    child: widget.itemBuilder(context, topSpread),
                  ),
                ),
              ),
              IgnorePointer(
                child: CustomPaint(
                  painter: _PageCurlOverlayPainter(
                    foldRatio: foldRatio,
                    touchYRatio: _touchYRatio,
                    isDoublePage: widget.isDoublePage,
                    curlBackColor: widget.curlBackColor,
                    shadowColor: widget.shadowColor,
                    backsideImage: dir == 1 ? _backsideSnapshot : null,
                  ),
                ),
              ),
            ],
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: widget.blockSwipe || widget.spreadCount <= 1
              ? null
              : (d) => _onHorizontalDragStart(d, constraints),
          onHorizontalDragUpdate: widget.blockSwipe || widget.spreadCount <= 1
              ? null
              : (d) => _onHorizontalDragUpdate(d, constraints),
          onHorizontalDragEnd: widget.blockSwipe || widget.spreadCount <= 1
              ? null
              : _onHorizontalDragEnd,
          onHorizontalDragCancel:
              dir == null ? null : _cancelActiveTurn,
          child: content,
        );
      },
    );
  }
}

class _CreaseGeometry {
  _CreaseGeometry({
    required Size size,
    required double foldRatio,
    required double touchYRatio,
  }) {
    final f = foldRatio.clamp(0.0, 1.0);
    arch = math.sin(math.pi * f);
    final tilt = (touchYRatio - 0.5) * 0.22 * arch;
    topX = (f - tilt).clamp(0.0, 1.0) * size.width;
    botX = (f + tilt).clamp(0.0, 1.0) * size.width;
    midX = (topX + botX) * 0.5;

    final maxAvailWidth = math.min(topX, botX).clamp(0.0, size.width);
    final desiredWidth = (size.width * 0.22 + 14.0) * arch;
    curlWidth = math.min(maxAvailWidth, desiredWidth);

    flapTopX = math.max(0.0, topX - curlWidth);
    flapBotX = math.max(0.0, botX - curlWidth);
    final bow = curlWidth * 0.16 * (1.0 - (touchYRatio - 0.5).abs());
    flapMidCtrl = Offset(
      math.max(0.0, ((flapTopX + flapBotX) * 0.5) - bow),
      size.height * touchYRatio,
    );
  }

  late final double arch;
  late final double topX;
  late final double botX;
  late final double midX;
  late final double curlWidth;
  late final double flapTopX;
  late final double flapBotX;
  late final Offset flapMidCtrl;
}

class _PageCurlFrontClipper extends CustomClipper<Path> {
  const _PageCurlFrontClipper({
    required this.foldRatio,
    required this.touchYRatio,
  });

  final double foldRatio;
  final double touchYRatio;

  @override
  Path getClip(Size size) {
    final g = _CreaseGeometry(
      size: size,
      foldRatio: foldRatio,
      touchYRatio: touchYRatio,
    );
    return Path()
      ..moveTo(0, 0)
      ..lineTo(g.topX, 0)
      ..lineTo(g.botX, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _PageCurlFrontClipper oldClipper) {
    return oldClipper.foldRatio != foldRatio ||
        oldClipper.touchYRatio != touchYRatio;
  }
}

class _PageCurlOverlayPainter extends CustomPainter {
  const _PageCurlOverlayPainter({
    required this.foldRatio,
    required this.touchYRatio,
    required this.isDoublePage,
    required this.curlBackColor,
    required this.shadowColor,
    this.backsideImage,
  });

  final double foldRatio;
  final double touchYRatio;
  final bool isDoublePage;
  final Color curlBackColor;
  final Color shadowColor;
  final ui.Image? backsideImage;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final g = _CreaseGeometry(
      size: size,
      foldRatio: foldRatio,
      touchYRatio: touchYRatio,
    );
    if (g.arch <= 0.004) return;

    final h = size.height;

    // 1. Cast drop shadow onto the revealed underneath page (right of crease).
    final rightShadowW = (22.0 + size.width * 0.055) * g.arch;
    final rightTopX = math.min(size.width, g.topX + rightShadowW);
    final rightBotX = math.min(size.width, g.botX + rightShadowW);
    final underShadowPath = Path()
      ..moveTo(g.topX, 0)
      ..lineTo(rightTopX, 0)
      ..lineTo(rightBotX, h)
      ..lineTo(g.botX, h)
      ..close();
    canvas.drawPath(
      underShadowPath,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(g.midX, h * 0.5),
          Offset(g.midX + rightShadowW, h * 0.5),
          [
            shadowColor.withValues(alpha: 0.34 * g.arch),
            shadowColor.withValues(alpha: 0.12 * g.arch),
            shadowColor.withValues(alpha: 0.0),
          ],
          const [0.0, 0.45, 1.0],
        ),
    );

    if (g.curlWidth <= 0.5) return;

    // 2. Soft shadow cast leftward from the rolled outer paper edge onto front page.
    final leftShadowW = (10.0 + size.width * 0.025) * g.arch;
    final leftShadowTopX = math.max(0.0, g.flapTopX - leftShadowW);
    final leftShadowBotX = math.max(0.0, g.flapBotX - leftShadowW);
    final topShadowPath = Path()
      ..moveTo(leftShadowTopX, 0)
      ..lineTo(g.flapTopX, 0)
      ..quadraticBezierTo(g.flapMidCtrl.dx, g.flapMidCtrl.dy, g.flapBotX, h)
      ..lineTo(leftShadowBotX, h)
      ..close();
    canvas.drawPath(
      topShadowPath,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(g.midX - g.curlWidth - leftShadowW, h * 0.5),
          Offset(g.midX - g.curlWidth, h * 0.5),
          [
            shadowColor.withValues(alpha: 0.0),
            shadowColor.withValues(alpha: 0.22 * g.arch),
          ],
        ),
    );

    // 3. Curled cylinder paper flap.
    final flapPath = Path()
      ..moveTo(g.topX, 0)
      ..lineTo(g.botX, h)
      ..lineTo(g.flapBotX, h)
      ..quadraticBezierTo(g.flapMidCtrl.dx, g.flapMidCtrl.dy, g.flapTopX, 0)
      ..close();

    canvas.save();
    canvas.clipPath(flapPath);
    canvas.drawPaint(Paint()..color = curlBackColor);

    final img = backsideImage;
    if (img != null && img.width > 0 && img.height > 0) {
      canvas.save();
      canvas.translate(g.midX, 0);
      canvas.scale(-1.0, 1.0);
      canvas.translate(-g.midX, 0);
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Offset.zero & size,
        Paint()
          ..filterQuality = FilterQuality.low
          ..color = const Color.fromRGBO(255, 255, 255, 0.16),
      );
      canvas.restore();
    }

    final flapMidX = (g.flapTopX + g.flapBotX) * 0.5;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(flapMidX, h * 0.5),
          Offset(g.midX, h * 0.5),
          [
            shadowColor.withValues(alpha: 0.14 * g.arch),
            Colors.white.withValues(alpha: 0.28 * g.arch),
            shadowColor.withValues(alpha: 0.04 * g.arch),
            shadowColor.withValues(alpha: 0.26 * g.arch),
          ],
          const [0.0, 0.30, 0.68, 1.0],
        ),
    );
    canvas.restore();

    // 4. Center spine shading during landscape two-page spread turns.
    if (isDoublePage) {
      final spineProximity =
          (1.0 - (foldRatio - 0.5).abs() * 4.0).clamp(0.0, 1.0);
      if (spineProximity > 0.01) {
        final spineX = size.width * 0.5;
        canvas.drawRect(
          Rect.fromLTRB(spineX - 18, 0, spineX + 18, h),
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(spineX - 18, 0),
              Offset(spineX + 18, 0),
              [
                Colors.transparent,
                shadowColor.withValues(alpha: 0.14 * spineProximity),
                Colors.transparent,
              ],
              const [0.0, 0.5, 1.0],
            ),
        );
      }
    }

    // 5. Crisp outer paper rim along the curled edge.
    final rimPath = Path()
      ..moveTo(g.flapTopX, 0)
      ..quadraticBezierTo(g.flapMidCtrl.dx, g.flapMidCtrl.dy, g.flapBotX, h);
    canvas.drawPath(
      rimPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = shadowColor.withValues(alpha: 0.15 * g.arch),
    );
  }

  @override
  bool shouldRepaint(covariant _PageCurlOverlayPainter oldDelegate) {
    return oldDelegate.foldRatio != foldRatio ||
        oldDelegate.touchYRatio != touchYRatio ||
        oldDelegate.isDoublePage != isDoublePage ||
        oldDelegate.curlBackColor != curlBackColor ||
        oldDelegate.shadowColor != shadowColor ||
        !identical(oldDelegate.backsideImage, backsideImage);
  }
}

import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../app/theme/reading_themes.dart';
import '../../curator_search/domain/curator_avatar_config.dart';
import '../../curator_search/presentation/widgets/curator_avatar_widget.dart';

/// Classical architectural doorway entrance rendered over the live Home view
/// so Drift data hydrates in parallel with zero cold-start blocking.
///
/// Plays the chosen character's reception video
/// ([CuratorCharacter.entranceVideoAsset], double doors swinging outward while
/// the character greets the reader) and cuts
/// cleanly via fade-out/fade-in to the reading desk. When video playback is
/// unavailable (e.g., headless VM tests), falls back to the 3D outward-swinging
/// doorway animation. Tapping anywhere skips immediately.
class LibraryEntranceOverlay extends StatefulWidget {
  const LibraryEntranceOverlay({
    super.key,
    required this.onCompleted,
    this.avatarConfig = const CuratorAvatarConfig(),
    this.duration = const Duration(milliseconds: 1200),
    this.enableVideo = true,
    this.videoAssetPath,
  });

  final VoidCallback onCompleted;
  final CuratorAvatarConfig avatarConfig;
  final Duration duration;
  final bool enableVideo;
  /// Overrides the video of [avatarConfig]'s character.
  final String? videoAssetPath;

  String get resolvedVideoAsset =>
      videoAssetPath ?? avatarConfig.character.entranceVideoAsset;

  @override
  State<LibraryEntranceOverlay> createState() => _LibraryEntranceOverlayState();
}

class _LibraryEntranceOverlayState extends State<LibraryEntranceOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _fadeOutController;
  VideoPlayerController? _videoController;
  Timer? _initTimeoutTimer;

  bool _finished = false;
  bool _fallbackActive = false;
  bool _videoReady = false;
  bool _fadingOut = false;
  bool _videoInitInFlight = false;
  bool _cancelPendingVideo = false;
  bool _videoDisposed = false;

  bool get _shouldAttemptVideo {
    if (!widget.enableVideo) return false;
    try {
      if (Platform.environment.containsKey('FLUTTER_TEST')) {
        return false;
      }
      return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _completeOnce();
        }
      });
    _fadeOutController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _videoReady) {
          _completeOnce();
        }
      });

    if (_shouldAttemptVideo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_finished && !_fallbackActive) {
          unawaited(_initVideo());
        }
      });
    } else {
      _activateFallbackAnimation();
    }
  }

  Future<void> _initVideo() async {
    _initTimeoutTimer = Timer(const Duration(milliseconds: 3000), () {
      if (mounted && !_videoReady && !_finished) {
        _activateFallbackAnimation();
      }
    });

    VideoPlayerController? controller;
    try {
      controller = VideoPlayerController.asset(widget.resolvedVideoAsset);
      _videoController = controller;
      _videoInitInFlight = true;
      _cancelPendingVideo = false;
      _videoDisposed = false;
      try {
        await controller.initialize();
      } finally {
        _videoInitInFlight = false;
      }

      if (!mounted || _finished || _fallbackActive || _cancelPendingVideo) {
        _disposeVideoControllerOnce(controller);
        return;
      }

      _initTimeoutTimer?.cancel();
      await controller.setLooping(false);
      await controller.setVolume(1.0);
      if (!mounted || _finished || _fallbackActive || _cancelPendingVideo) {
        _disposeVideoControllerOnce(controller);
        return;
      }
      controller.addListener(_onVideoTick);
      setState(() => _videoReady = true);
      await controller.play();
    } catch (_) {
      _initTimeoutTimer?.cancel();
      if (controller != null) {
        _disposeVideoControllerOnce(controller);
      }
      if (mounted && !_finished) {
        _activateFallbackAnimation();
      }
    }
  }

  void _onVideoTick() {
    final controller = _videoController;
    if (controller == null || !mounted || _finished) return;
    final val = controller.value;
    if (val.hasError) {
      _activateFallbackAnimation();
      return;
    }
    if (!val.isInitialized) return;

    final duration = val.duration;
    final position = val.position;
    if (duration > Duration.zero) {
      final remaining = duration - position;
      if (remaining <= const Duration(milliseconds: 550) && !_fadingOut) {
        _fadingOut = true;
        _fadeOutController.forward();
      }
      if (val.isCompleted || position >= duration) {
        if (!_fadingOut) {
          _fadingOut = true;
          _fadeOutController.forward();
        } else if (!_fadeOutController.isAnimating) {
          _completeOnce();
        }
      }
    }
  }

  void _activateFallbackAnimation() {
    if (_fallbackActive || _finished || !mounted) return;
    _initTimeoutTimer?.cancel();
    _disposeVideoController();
    setState(() {
      _fallbackActive = true;
      _videoReady = false;
    });
    _controller.forward(from: 0.0);
  }

  void _disposeVideoControllerOnce(VideoPlayerController controller) {
    if (_videoDisposed) return;
    _videoDisposed = true;
    if (identical(_videoController, controller)) {
      _videoController = null;
    }
    controller.removeListener(_onVideoTick);
    unawaited(controller.dispose().catchError((_) {}));
  }

  void _disposeVideoController() {
    final controller = _videoController;
    if (controller == null) return;
    controller.removeListener(_onVideoTick);
    if (_videoInitInFlight) {
      // Defer native release until initialize() returns to prevent double-dispose crashes.
      _cancelPendingVideo = true;
      _videoController = null;
      return;
    }
    _disposeVideoControllerOnce(controller);
  }

  void _completeOnce() {
    if (_finished || !mounted) return;
    _finished = true;
    _initTimeoutTimer?.cancel();
    _disposeVideoController();
    widget.onCompleted();
  }

  @override
  void dispose() {
    _initTimeoutTimer?.cancel();
    _disposeVideoController();
    _controller.dispose();
    _fadeOutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('library-entrance-overlay'),
      behavior: HitTestBehavior.opaque,
      onTap: _completeOnce,
      child: _videoReady && _videoController != null
          ? _buildVideoEntrance(_videoController!)
          : _fallbackActive
              ? _buildFallbackDoorEntrance(context)
              : _buildVideoLoadingBackdrop(),
    );
  }

  Widget _buildVideoLoadingBackdrop() {
    return const ColoredBox(
      color: Color(0xFF1A120B),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _HistoricalHallPainter(
              doorOpen: 0.0,
              depthScale: 0.94,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 28,
            child: Center(
              child: _SkipEntrancePill(
                label: 'Toque em qualquer ponto para pular',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoEntrance(VideoPlayerController controller) {
    final videoSize = controller.value.size;
    final aspectWidth = videoSize.width > 0 ? videoSize.width : 1280.0;
    final aspectHeight = videoSize.height > 0 ? videoSize.height : 720.0;

    return AnimatedBuilder(
      animation: _fadeOutController,
      builder: (context, _) {
        final fadeOutOpacity =
            1.0 - Curves.easeInOut.transform(_fadeOutController.value);
        return ColoredBox(
          color: const Color(0xFF1A120B),
          child: Opacity(
            opacity: fadeOutOpacity.clamp(0.0, 1.0),
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SizedBox.expand(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      alignment: Alignment(
                        widget.avatarConfig.character.entranceFocusX,
                        0,
                      ),
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: aspectWidth,
                        height: aspectHeight,
                        child: VideoPlayer(controller),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFF1A120B).withValues(alpha: 0.22),
                            Colors.transparent,
                            const Color(0xFF1A120B).withValues(alpha: 0.48),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 28,
                    child: Center(
                      child: _SkipEntrancePill(
                        label: 'Toque em qualquer ponto para pular',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFallbackDoorEntrance(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final doorOpen =
            Curves.easeOutCubic.transform((t / 0.62).clamp(0.0, 1.0));
        final curatorApproach =
            Curves.easeOutCubic.transform(((t - 0.16) / 0.60).clamp(0.0, 1.0));
        final fadeOut = t > 0.80 ? ((1.0 - t) / 0.20).clamp(0.0, 1.0) : 1.0;
        final archFade =
            (1.0 - ((t - 0.58) / 0.28).clamp(0.0, 1.0)).clamp(0.0, 1.0);

        // Positive Y rotation on left leaf and negative Y rotation on right leaf
        // swing both carved double doors outward toward the reader.
        final leftAngle = doorOpen * 1.38;
        final rightAngle = -doorOpen * 1.38;

        return ColoredBox(
          color: const Color(0xFF1A120B),
          child: Opacity(
            opacity: fadeOut,
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Warm illustrated library interior revealed behind doors.
                  Transform.scale(
                    scale: 1.0 + 0.08 * doorOpen,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          painter: _HistoricalHallPainter(
                            doorOpen: doorOpen,
                            depthScale: 0.94 + 0.06 * doorOpen,
                          ),
                        ),
                        ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                            sigmaX: 2.0,
                            sigmaY: 2.0,
                          ),
                          child: Image.asset(
                            'assets/flow/scenes/library_desk_scene.jpg',
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -0.1),
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0xFF1F140D).withValues(alpha: 0.42),
                                const Color(0xFF2B1D14).withValues(alpha: 0.25),
                                const Color(0xFF23160E).withValues(alpha: 0.58),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Welcoming Librarian curator + speech bubble.
                  Align(
                    alignment: Alignment(
                      0,
                      0.14 + (1.0 - curatorApproach) * 0.08,
                    ),
                    child: Opacity(
                      opacity: (0.25 + 0.75 * curatorApproach).clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 0.78 + curatorApproach * 0.24,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Opacity(
                              opacity: curatorApproach.clamp(0.0, 1.0),
                              child: const _WelcomeSpeechBubble(
                                title: 'Bem-vindo à sua Biblioteca!',
                                subtitle:
                                    'Seu acervo está pronto para a leitura.',
                              ),
                            ),
                            const SizedBox(height: 6),
                            CuratorAvatarWidget(
                              config: widget.avatarConfig,
                              expression: CuratorExpression.happy,
                              size: 112,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 3. Double carved wooden doors swinging outward in 3D perspective.
                  IgnorePointer(
                    child: Row(
                      children: [
                        Expanded(
                          child: Transform(
                            alignment: Alignment.centerLeft,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0014)
                              ..rotateY(leftAngle),
                            child: const _LibraryDoorLeaf(isLeft: true),
                          ),
                        ),
                        Expanded(
                          child: Transform(
                            alignment: Alignment.centerRight,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0014)
                              ..rotateY(rightAngle),
                            child: const _LibraryDoorLeaf(isLeft: false),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 4. Classical stone arch & "BIBLIOTECA" glass transom above doorway.
                  IgnorePointer(
                    child: Opacity(
                      opacity: archFade,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          height: MediaQuery.sizeOf(context).height * 0.25,
                          width: double.infinity,
                          child: const CustomPaint(
                            painter: _StoneArchTransomPainter(),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 5. Tap-to-skip pill at bottom.
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 28,
                    child: Center(
                      child: _SkipEntrancePill(
                        label: 'Toque em qualquer ponto para entrar',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SkipEntrancePill extends StatelessWidget {
  const _SkipEntrancePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFFD4A359).withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
}

/// Optional standalone route wrapper around [LibraryEntranceOverlay].
class LibraryEntranceScreen extends StatelessWidget {
  const LibraryEntranceScreen({
    super.key,
    required this.onFinished,
    this.avatarConfig = const CuratorAvatarConfig(),
  });

  final VoidCallback onFinished;
  final CuratorAvatarConfig avatarConfig;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LibraryEntranceOverlay(
        avatarConfig: avatarConfig,
        onCompleted: onFinished,
      ),
    );
  }
}

class _WelcomeSpeechBubble extends StatelessWidget {
  const _WelcomeSpeechBubble({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 270),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFFFBF5E6),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF7A5636), width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppPalettes.inkPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppPalettes.inkPrimary.withValues(alpha: 0.78),
                  fontSize: 11.8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(
          width: 24,
          height: 11,
          child: CustomPaint(painter: _SpeechTailPainter()),
        ),
      ],
    );
  }
}

class _SpeechTailPainter extends CustomPainter {
  const _SpeechTailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final fill = Path()
      ..moveTo(cx - 10, 0)
      ..lineTo(cx, size.height)
      ..lineTo(cx + 10, 0)
      ..close();
    canvas.drawPath(fill, Paint()..color = const Color(0xFFFBF5E6));

    final border = Path()
      ..moveTo(cx - 10, 0)
      ..lineTo(cx, size.height)
      ..lineTo(cx + 10, 0);
    canvas.drawPath(
      border,
      Paint()
        ..color = const Color(0xFF7A5636)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LibraryDoorLeaf extends StatelessWidget {
  const _LibraryDoorLeaf({required this.isLeft});

  final bool isLeft;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DoorLeafPainter(isLeft: isLeft),
      child: const SizedBox.expand(),
    );
  }
}

class _DoorLeafPainter extends CustomPainter {
  const _DoorLeafPainter({required this.isLeft});

  final bool isLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final woodPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF6B4229), Color(0xFF4C2C1A), Color(0xFF3A2013)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, woodPaint);

    // Subtle vertical oak planks
    final grain = Paint()
      ..color = Colors.black.withValues(alpha: 0.16)
      ..strokeWidth = 1.0;
    for (var x = 18.0; x < size.width; x += 26.0) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grain);
    }

    // Center seam border
    final seamX = isLeft ? size.width - 1.5 : 1.5;
    canvas.drawLine(
      Offset(seamX, 0),
      Offset(seamX, size.height),
      Paint()
        ..color = const Color(0xFF23130A)
        ..strokeWidth = 3.0,
    );

    // Three classical carved inset door panels
    final panelStroke = Paint()
      ..color = const Color(0xFFC5A888).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final panelShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    const leftPad = 14.0;
    final width = (size.width - 28).clamp(10.0, size.width);
    final segments = [
      (top: size.height * 0.21, h: size.height * 0.18),
      (top: size.height * 0.42, h: size.height * 0.25),
      (top: size.height * 0.70, h: size.height * 0.22),
    ];
    for (final seg in segments) {
      final r = Rect.fromLTWH(leftPad, seg.top, width, seg.h);
      canvas.drawRect(r.shift(const Offset(1, 1)), panelShadow);
      canvas.drawRect(r, panelStroke);
    }

    // Brass handle plate & lever
    final handleX = isLeft ? size.width - 22 : 22.0;
    final handleY = size.height * 0.53;
    final brass = Paint()..color = const Color(0xFFD6B47E);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(handleX, handleY), width: 9, height: 28),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF9C7B48),
    );
    canvas.drawCircle(Offset(handleX, handleY - 5), 5.5, brass);
  }

  @override
  bool shouldRepaint(covariant _DoorLeafPainter oldDelegate) =>
      oldDelegate.isLeft != isLeft;
}

class _StoneArchTransomPainter extends CustomPainter {
  const _StoneArchTransomPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stoneLight = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFB9AFA1), Color(0xFF9B8F7E)],
      ).createShader(Offset.zero & size);
    final archLine = Paint()
      ..color = const Color(0xFF5A4E41)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final lintelY = size.height * 0.78;
    final archCenter = Offset(size.width / 2, lintelY);
    final archRx = size.width * 0.45;
    final archRy = lintelY * 0.90;
    final archRect = Rect.fromCenter(
      center: archCenter,
      width: archRx * 2,
      height: archRy * 2,
    );

    // Clip everything strictly above lintel bottom so no ellipse spills over doors.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));

    // Stone spandrel purely above the lintel.
    final spandrelClip = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, lintelY))
      ..addOval(archRect);
    spandrelClip.fillType = PathFillType.evenOdd;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, lintelY));
    canvas.drawPath(spandrelClip, stoneLight);
    canvas.restore();

    // Transom radial window mullions & dark glass backdrop above lintelY.
    canvas.save();
    canvas.clipPath(
      Path()
        ..moveTo(archCenter.dx - archRx, lintelY)
        ..arcTo(archRect, 3.14159, 3.14159, false)
        ..close(),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, lintelY),
      Paint()..color = const Color(0xFF3E3024).withValues(alpha: 0.74),
    );
    final mullion = Paint()
      ..color = const Color(0xFF6B5847)
      ..strokeWidth = 2.5;
    for (final ratio in [-0.45, 0.0, 0.45]) {
      canvas.drawLine(
        archCenter,
        Offset(archCenter.dx + archRx * ratio, 0),
        mullion,
      );
    }
    canvas.restore();

    // Inner stone lintel beam + "BIBLIOTECA" plaque
    canvas.drawRect(
      Rect.fromLTWH(0, lintelY, size.width, size.height - lintelY),
      Paint()..color = const Color(0xFFA79C8E),
    );
    canvas.drawLine(
      Offset(0, lintelY),
      Offset(size.width, lintelY),
      archLine,
    );
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      archLine,
    );
    canvas.drawArc(archRect, 3.14159, 3.14159, false, archLine);
    canvas.restore();

    final pb = TextPainter(
      text: const TextSpan(
        text: 'BIBLIOTECA',
        style: TextStyle(
          fontFamily: 'Georgia',
          color: Color(0xFF2B2118),
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 3.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    pb.paint(
      canvas,
      Offset(
        (size.width - pb.width) / 2,
        lintelY + (size.height - lintelY - pb.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HistoricalHallPainter extends CustomPainter {
  const _HistoricalHallPainter({
    required this.doorOpen,
    required this.depthScale,
  });

  final double doorOpen;
  final double depthScale;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF2B1D14), Color(0xFF523826), Color(0xFF8E6B4B)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    final shelfPaint = Paint()
      ..color = const Color(0xFF3A2518).withValues(alpha: 0.72);
    final w = size.width * depthScale;
    final left = (size.width - w) * 0.5;
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.22 + i * 0.13);
      canvas.drawRect(Rect.fromLTWH(left + 24, y, w - 48, 8), shelfPaint);
    }

    final deskPaint = Paint()..color = const Color(0xFFB5926E);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.76, size.width, size.height * 0.24),
      deskPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HistoricalHallPainter oldDelegate) =>
      oldDelegate.doorOpen != doorOpen || oldDelegate.depthScale != depthScale;
}

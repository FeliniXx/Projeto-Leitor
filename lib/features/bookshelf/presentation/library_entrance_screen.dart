import 'package:material_ui/material_ui.dart';

import '../../../app/theme/reading_themes.dart';
import '../../curator_search/domain/curator_avatar_config.dart';
import '../../curator_search/presentation/widgets/curator_avatar_widget.dart';

/// Lightweight <1.5s vector entrance sequence rendered over the live Home view
/// so Drift data hydrates in parallel with zero cold-start blocking.
///
/// Tapping anywhere on the screen skips immediately to the Reading Desk.
class LibraryEntranceOverlay extends StatefulWidget {
  const LibraryEntranceOverlay({
    super.key,
    required this.onCompleted,
    this.avatarConfig = const CuratorAvatarConfig(),
    this.duration = const Duration(milliseconds: 1200),
  });

  final VoidCallback onCompleted;
  final CuratorAvatarConfig avatarConfig;
  final Duration duration;

  @override
  State<LibraryEntranceOverlay> createState() => _LibraryEntranceOverlayState();
}

class _LibraryEntranceOverlayState extends State<LibraryEntranceOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _completeOnce();
        }
      })
      ..forward();
  }

  void _completeOnce() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onCompleted();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('library-entrance-overlay'),
      behavior: HitTestBehavior.opaque,
      onTap: _completeOnce,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final doorOpen = Curves.easeOutCubic.transform((t / 0.58).clamp(0.0, 1.0));
          final curatorApproach =
              Curves.easeOutCubic.transform(((t - 0.18) / 0.65).clamp(0.0, 1.0));
          final fadeOut = t > 0.85 ? ((1.0 - t) / 0.15).clamp(0.0, 1.0) : 1.0;

          return Opacity(
            opacity: fadeOut,
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: [
                // Background depth hall with distant wood shelves (parallax).
                CustomPaint(
                  painter: _HistoricalHallPainter(
                    doorOpen: doorOpen,
                    depthScale: 0.92 + 0.08 * doorOpen,
                  ),
                ),
                // Approaching Curator walking toward the Reading Desk.
                Align(
                  alignment: Alignment(
                    0,
                    0.06 + (1.0 - curatorApproach) * 0.10,
                  ),
                  child: Transform.scale(
                    scale: 0.55 + curatorApproach * 0.55,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CuratorAvatarWidget(
                          config: widget.avatarConfig,
                          expression: CuratorExpression.happy,
                          size: 92,
                        ),
                        const SizedBox(height: 10),
                        Opacity(
                          opacity: curatorApproach.clamp(0.0, 1.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppPalettes.warmWoodLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppPalettes.shelfLedge),
                            ),
                            child: const Text(
                              'Bem-vindo à sua Biblioteca',
                              style: TextStyle(
                                color: AppPalettes.inkPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Left & right carved doors sliding/swinging open outward.
                IgnorePointer(
                  child: Row(
                    children: [
                      Expanded(
                        child: Transform.translate(
                          offset: Offset(
                            -MediaQuery.sizeOf(context).width * 0.52 * doorOpen,
                            0,
                          ),
                          child: const _LibraryDoorLeaf(isLeft: true),
                        ),
                      ),
                      Expanded(
                        child: Transform.translate(
                          offset: Offset(
                            MediaQuery.sizeOf(context).width * 0.52 * doorOpen,
                            0,
                          ),
                          child: const _LibraryDoorLeaf(isLeft: false),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 28,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Toque em qualquer ponto para entrar',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ),
          );
        },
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
        colors: [Color(0xFF5A3724), Color(0xFF3E2416)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, woodPaint);

    final trimPaint = Paint()
      ..color = const Color(0xFFC5A888)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final inset = Rect.fromLTWH(
      14,
      24,
      (size.width - 28).clamp(8.0, size.width),
      (size.height - 48).clamp(8.0, size.height),
    );
    canvas.drawRect(inset, trimPaint);

    final handleX = isLeft ? size.width - 22 : 22.0;
    final handlePaint = Paint()..color = const Color(0xFFD6B47E);
    canvas.drawCircle(Offset(handleX, size.height * 0.52), 7, handlePaint);
  }

  @override
  bool shouldRepaint(covariant _DoorLeafPainter oldDelegate) =>
      oldDelegate.isLeft != isLeft;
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

    // Distant library arches & warm shelves silhouette with gentle parallax.
    final shelfPaint = Paint()
      ..color = const Color(0xFF3A2518).withValues(alpha: 0.72);
    final w = size.width * depthScale;
    final left = (size.width - w) * 0.5;
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.20 + i * 0.13);
      canvas.drawRect(Rect.fromLTWH(left + 24, y, w - 48, 8), shelfPaint);
    }

    // Warm reading desk horizon at bottom.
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

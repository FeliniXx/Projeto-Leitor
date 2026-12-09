import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/daos/books_dao.dart';
import '../../../curator_search/domain/curator_avatar_config.dart';
import '../../../curator_search/domain/wake_word_engine.dart';
import '../../../curator_search/presentation/widgets/curator_avatar_widget.dart';
import '../../domain/bookshelf_metrics.dart';

/// Illustrated library scene behind the Reading Desk featuring:
/// 1. Background wooden shelves filled with warm decorative library volumes
///    while no user PDF has been imported, transitioning to the user's real
///    loaded books (`collectionBooks`) once imported.
/// 2. The animated Librarian curator across the table who points either to
///    started books on the desk (to resume) or toward the shelves (to import or
///    pick a book to start reading).
/// 3. Perspective walnut desk surface in front of the reader displaying pens,
///    highlighters, and opened/stacked started books.
class CuratorDeskStage extends StatefulWidget {
  const CuratorDeskStage({
    super.key,
    required this.collectionBooks,
    required this.avatarConfig,
    required this.wakeWordEnabled,
    required this.wakeWordState,
    required this.triggerPresentation,
    this.inProgressBooks = const [],
    this.activeReadingCount,
    required this.onActivateCurator,
  });

  final List<BookWithProgress> collectionBooks;
  final List<BookWithProgress> inProgressBooks;
  final CuratorAvatarConfig avatarConfig;
  final bool wakeWordEnabled;
  final WakeWordState wakeWordState;
  final bool triggerPresentation;
  final int? activeReadingCount;
  final VoidCallback onActivateCurator;

  @override
  State<CuratorDeskStage> createState() => _CuratorDeskStageState();
}

class _CuratorDeskStageState extends State<CuratorDeskStage>
    with TickerProviderStateMixin {
  late final AnimationController _presentController;
  late final AnimationController _idleController;

  @override
  void initState() {
    super.initState();
    _presentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();

    if (widget.triggerPresentation) {
      _presentController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant CuratorDeskStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.triggerPresentation && widget.triggerPresentation) {
      _presentController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _presentController.dispose();
    _idleController.dispose();
    super.dispose();
  }

  String _buildGreeting(int resolvedActiveCount) {
    if (widget.inProgressBooks.isNotEmpty) {
      if (widget.inProgressBooks.length == 1) {
        final raw = widget.inProgressBooks.first.book.title.trim();
        final shortTitle =
            raw.length <= 26 ? raw : '${raw.substring(0, 25).trimRight()}…';
        return 'Retome "$shortTitle" aqui na mesa!';
      }
      return 'Suas leituras em andamento estão aqui na mesa!';
    }
    if (resolvedActiveCount > 0) {
      return 'Suas leituras estão aqui na mesa. Toque para retomar!';
    }
    if (widget.collectionBooks.isEmpty) {
      return 'Importe um PDF para a prateleira e comece sua leitura!';
    }
    return 'Escolha um livro na prateleira ao fundo para trazer à mesa!';
  }

  @override
  Widget build(BuildContext context) {
    final isListening =
        widget.wakeWordEnabled && widget.wakeWordState == WakeWordState.listening;
    final resolvedActiveCount =
        widget.activeReadingCount ?? widget.inProgressBooks.length;
    final hasActiveReadings =
        widget.inProgressBooks.isNotEmpty || resolvedActiveCount > 0;
    final greeting = _buildGreeting(resolvedActiveCount);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 200),
        child: SizedBox(
          height: 214,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation:
                    Listenable.merge([_presentController, _idleController]),
                builder: (context, _) {
                  final present = Curves.easeOutCubic.transform(
                    _presentController.value,
                  );
                  return CustomPaint(
                    painter: _DeskStagePainter(
                      collectionBooks: widget.collectionBooks,
                      inProgressBooks: widget.inProgressBooks,
                      hasActiveReadings: hasActiveReadings,
                      avatarConfig: widget.avatarConfig,
                      presentProgress: present,
                      idlePhase: _idleController.value,
                    ),
                  );
                },
              ),

              // Non-librarian custom avatar fallback centered behind desk
              if (widget.avatarConfig.body != CuratorBodyStyle.librarian)
                Align(
                  alignment: const Alignment(0.32, 0.10),
                  child: CuratorAvatarWidget(
                    config: widget.avatarConfig,
                    expression: isListening
                        ? CuratorExpression.listening
                        : CuratorExpression.happy,
                    size: 92,
                  ),
                ),

              // Top-left Mesa de Leitura badge + count
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF28180E).withValues(alpha: 0.80),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFD4A359).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        size: 15,
                        color: Color(0xFFF6EFE2),
                      ),
                      const SizedBox(width: 6),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Mesa de Leitura',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFFBF5E6),
                            ),
                          ),
                          Text(
                            resolvedActiveCount == 0
                                ? 'Nenhum livro iniciado ainda'
                                : '$resolvedActiveCount '
                                    '${resolvedActiveCount == 1 ? 'leitura ativa' : 'leituras ativas'}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFFE7D7BD),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Interactive cordial speech bubble next to Librarian
              Positioned(
                left: 10,
                top: 56,
                child: InkWell(
                  key: const ValueKey('curator-activate-button'),
                  onTap: widget.onActivateCurator,
                  borderRadius: BorderRadius.circular(14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        constraints: const BoxConstraints(maxWidth: 194),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBF5E6).withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF7A5636),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.24),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isListening
                                      ? Icons.mic_rounded
                                      : Icons.waving_hand_rounded,
                                  size: 13,
                                  color: isListening
                                      ? AppPalettes.ribbonRed
                                      : const Color(0xFF8C5A2B),
                                ),
                                const SizedBox(width: 4),
                                const Text(
                                  'Curador',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppPalettes.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              greeting,
                              style: TextStyle(
                                fontSize: 10.6,
                                height: 1.22,
                                fontWeight: FontWeight.w600,
                                color: AppPalettes.inkPrimary
                                    .withValues(alpha: 0.88),
                              ),
                            ),
                            if (widget.wakeWordEnabled)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  isListening
                                      ? '"Hey, Curador!" ativo'
                                      : 'Voz aguardando',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: isListening
                                        ? AppPalettes.ribbonRed
                                        : AppPalettes.inkPrimary
                                            .withValues(alpha: 0.65),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 8,
                        height: 16,
                        child: CustomPaint(painter: _RightSpeechTailPainter()),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RightSpeechTailPainter extends CustomPainter {
  const _RightSpeechTailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final fill = Path()
      ..moveTo(0, cy - 6)
      ..lineTo(size.width, cy)
      ..lineTo(0, cy + 6)
      ..close();
    canvas.drawPath(fill, Paint()..color = const Color(0xFFFBF5E6));

    final border = Path()
      ..moveTo(0, cy - 6)
      ..lineTo(size.width, cy)
      ..lineTo(0, cy + 6);
    canvas.drawPath(
      border,
      Paint()
        ..color = const Color(0xFF7A5636)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DeskStagePainter extends CustomPainter {
  const _DeskStagePainter({
    required this.collectionBooks,
    required this.inProgressBooks,
    required this.hasActiveReadings,
    required this.avatarConfig,
    required this.presentProgress,
    required this.idlePhase,
  });

  final List<BookWithProgress> collectionBooks;
  final List<BookWithProgress> inProgressBooks;
  final bool hasActiveReadings;
  final CuratorAvatarConfig avatarConfig;
  final double presentProgress;
  final double idlePhase;

  static const _decorativeColors = [
    Color(0xFF7C3238),
    Color(0xFF2F5D50),
    Color(0xFF2C4364),
    Color(0xFFB07D3B),
    Color(0xFF8E4A2D),
    Color(0xFF5A6B3F),
    Color(0xFF5D3B5E),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final deskTopY = h - 44.0;

    // 1. Warm interior wall + sunlit right library window
    canvas.drawRect(
      Offset.zero & Size(w, deskTopY),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF473120), Color(0xFF694B32), Color(0xFF836849)],
        ).createShader(Rect.fromLTWH(0, 0, w, deskTopY)),
    );

    _paintWindowAndGlobe(canvas, w, deskTopY);
    _paintBackgroundBookcase(canvas, w, deskTopY);

    // 2. Illustrated Librarian presenter across the desk
    if (avatarConfig.body == CuratorBodyStyle.librarian) {
      _paintCordialLibrarian(canvas, w, deskTopY);
    }

    // 3. Foreground walnut desk surface with pens, highlighters & started books
    _paintDeskSurfaceProps(canvas, w, h, deskTopY);
  }

  void _paintWindowAndGlobe(Canvas canvas, double w, double deskTopY) {
    final winLeft = w * 0.74;
    final winRect = Rect.fromLTWH(winLeft, 8, w * 0.22, deskTopY * 0.68);
    canvas.drawRRect(
      RRect.fromRectAndRadius(winRect, const Radius.circular(6)),
      Paint()..color = const Color(0xFFF3ECD2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(winRect, const Radius.circular(6)),
      Paint()
        ..color = const Color(0xFF3E2818)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
    canvas.drawLine(
      Offset(winRect.center.dx, winRect.top),
      Offset(winRect.center.dx, winRect.bottom),
      Paint()
        ..color = const Color(0xFF533722)
        ..strokeWidth = 2.0,
    );
    canvas.drawLine(
      Offset(winRect.left, winRect.center.dy),
      Offset(winRect.right, winRect.center.dy),
      Paint()
        ..color = const Color(0xFF533722)
        ..strokeWidth = 2.0,
    );

    final lightPath = Path()
      ..moveTo(winRect.left, winRect.top)
      ..lineTo(winRect.right, winRect.bottom)
      ..lineTo(winRect.left - w * 0.22, deskTopY)
      ..lineTo(winRect.left - w * 0.30, deskTopY)
      ..close();
    canvas.drawPath(
      lightPath,
      Paint()..color = const Color(0xFFFFF3C4).withValues(alpha: 0.14),
    );

    final globeCenter = Offset(w * 0.89, deskTopY - 22);
    canvas.drawCircle(
      globeCenter,
      14,
      Paint()..color = const Color(0xFF5C8D89),
    );
    canvas.drawCircle(
      Offset(globeCenter.dx - 3, globeCenter.dy - 2),
      5,
      Paint()..color = const Color(0xFF8FB996),
    );
    canvas.drawCircle(
      globeCenter,
      14,
      Paint()
        ..color = const Color(0xFF3A2416)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawLine(
      Offset(globeCenter.dx, globeCenter.dy + 14),
      Offset(globeCenter.dx, deskTopY),
      Paint()
        ..color = const Color(0xFF4A2F1D)
        ..strokeWidth = 3,
    );
  }

  void _paintBackgroundBookcase(Canvas canvas, double w, double deskTopY) {
    final caseRect = Rect.fromLTWH(6, 6, w * 0.70, deskTopY - 6);
    canvas.drawRect(caseRect, Paint()..color = const Color(0xFF3B2415));
    canvas.drawRect(
      caseRect,
      Paint()
        ..color = const Color(0xFF26150B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final midX = caseRect.left + caseRect.width * 0.52;
    canvas.drawLine(
      Offset(midX, caseRect.top),
      Offset(midX, caseRect.bottom),
      Paint()
        ..color = const Color(0xFF5D3A24)
        ..strokeWidth = 4,
    );

    final rowYs = [deskTopY * 0.44, deskTopY * 0.86];
    for (var rowIdx = 0; rowIdx < rowYs.length; rowIdx++) {
      final shelfY = rowYs[rowIdx];
      canvas.drawRect(
        Rect.fromLTWH(caseRect.left, shelfY, caseRect.width, 6),
        Paint()..color = const Color(0xFF6B4429),
      );

      if (collectionBooks.isEmpty) {
        _paintDecorativeShelfRow(
          canvas: canvas,
          caseRect: caseRect,
          midX: midX,
          shelfY: shelfY,
          rowIdx: rowIdx,
        );
        continue;
      }

      // Replace decorative books with the user's real imported library volumes.
      final split = (collectionBooks.length / 2).ceil();
      final startIdx = rowIdx == 0 ? 0 : split;
      final endIdx = rowIdx == 0
          ? split.clamp(0, collectionBooks.length)
          : collectionBooks.length;
      if (startIdx >= endIdx) continue;

      var cursorX = caseRect.left + 12.0;
      for (var i = startIdx; i < endIdx; i++) {
        final item = collectionBooks[i];
        final pages = item.book.pageCount;
        final spineW = (11.0 + (pages / 80.0)).clamp(11.0, 20.0);
        final spineH = (34.0 + (i % 3) * 5.0).clamp(32.0, 44.0);
        if (cursorX + spineW > caseRect.right - 10) break;
        if ((cursorX - midX).abs() < 6) {
          cursorX = midX + 6;
        }
        _paintBookSpine(
          canvas: canvas,
          rect: Rect.fromLTWH(cursorX, shelfY - spineH, spineW, spineH),
          color: BookshelfMetrics.parseHexColor(item.book.spineColorHex),
        );
        cursorX += spineW + 2.5;
      }
    }
  }

  void _paintDecorativeShelfRow({
    required Canvas canvas,
    required Rect caseRect,
    required double midX,
    required double shelfY,
    required int rowIdx,
  }) {
    var cursorX = caseRect.left + 10.0;
    var idx = rowIdx * 5;
    while (cursorX + 14 < caseRect.right - 12) {
      if ((cursorX - midX).abs() < 7) {
        cursorX = midX + 7;
        continue;
      }
      if (cursorX < midX && cursorX + 14 > midX - 4) {
        cursorX = midX + 7;
        continue;
      }

      final spineW = 10.5 + (idx % 3) * 2.4;
      final spineH = 30.0 + ((idx * 7) % 13);
      final color = _decorativeColors[idx % _decorativeColors.length];
      final bookRect = Rect.fromLTWH(cursorX, shelfY - spineH, spineW, spineH);

      final isTiltedBookend = cursorX > caseRect.right - 34;
      if (isTiltedBookend) {
        canvas.save();
        canvas.translate(bookRect.left, shelfY);
        canvas.rotate(-0.18);
        _paintBookSpine(
          canvas: canvas,
          rect: Rect.fromLTWH(0, -spineH, spineW, spineH),
          color: color,
        );
        canvas.restore();
        break;
      }

      _paintBookSpine(canvas: canvas, rect: bookRect, color: color);
      cursorX += spineW + 2.2;
      idx++;
    }
  }

  void _paintBookSpine({
    required Canvas canvas,
    required Rect rect,
    required Color color,
  }) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(1.5)),
      Paint()..color = color,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left + 1.5, rect.top + 5, rect.width - 3, 2),
      Paint()..color = const Color(0xFFE0B873).withValues(alpha: 0.72),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.right - 2.4, rect.top, 2.4, rect.height),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(1.5)),
      Paint()
        ..color = const Color(0xFF1F120A).withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  void _paintCordialLibrarian(Canvas canvas, double w, double deskTopY) {
    final bob = math.sin(idlePhase * math.pi * 2) * 1.5;
    final blink = idlePhase > 0.93;

    final cx = w * 0.67;
    final shoulderY = deskTopY - 40.0 + bob;
    final headCenter = Offset(cx, deskTopY - 82.0 + bob);
    const headRadius = 24.5;

    final sweaterColor = avatarConfig.accentColor;
    final sweaterShade =
        Color.lerp(sweaterColor, Colors.black, 0.16) ?? sweaterColor;
    final ink = Paint()
      ..color = const Color(0xFF2B2118)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Torso knit sweater behind desk edge
    final torso = Path()
      ..moveTo(cx - 46, deskTopY + 2)
      ..quadraticBezierTo(cx - 44, shoulderY - 6, cx, shoulderY - 8)
      ..quadraticBezierTo(cx + 44, shoulderY - 6, cx + 48, deskTopY + 2)
      ..close();
    canvas.drawPath(torso, Paint()..color = sweaterColor);
    canvas.drawPath(torso, ink);

    // Cream collared shirt V-neck
    final collar = Path()
      ..moveTo(cx - 14, shoulderY - 7)
      ..lineTo(cx, shoulderY + 12)
      ..lineTo(cx + 14, shoulderY - 7)
      ..close();
    canvas.drawPath(collar, Paint()..color = const Color(0xFFF4EBDC));
    canvas.drawPath(collar, ink..strokeWidth = 1.4);

    // Left arm resting relaxed behind desk
    final leftArm = Path()
      ..moveTo(cx + 28, shoulderY + 4)
      ..quadraticBezierTo(cx + 48, deskTopY - 12, cx + 38, deskTopY + 1)
      ..lineTo(cx + 22, deskTopY + 1)
      ..close();
    canvas.drawPath(leftArm, Paint()..color = sweaterShade);
    canvas.drawPath(leftArm, ink..strokeWidth = 1.5);

    // Dual cordial gesture:
    // - Started books present: arm reaches across desk toward foreground books.
    // - No started books yet: arm gestures upward/left toward background shelves.
    final shoulderAnchor = Offset(cx - 34, shoulderY + 8);
    final restElbow = Offset(cx - 44, deskTopY - 12);
    final restWrist = Offset(cx - 44, deskTopY - 4);

    final activeElbow = hasActiveReadings
        ? Offset(cx - 58, deskTopY - 12)
        : Offset(cx - 54, deskTopY - 30);
    final activeWrist = hasActiveReadings
        ? Offset(cx - 88, deskTopY - 3)
        : Offset(cx - 84, deskTopY - 52);

    final elbow = Offset.lerp(restElbow, activeElbow, presentProgress)!;
    final wrist = Offset.lerp(restWrist, activeWrist, presentProgress)!;

    final armPaint = Paint()
      ..color = sweaterColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final armOutline = Paint()
      ..color = const Color(0xFF2B2118)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 19.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final sleevePath = Path()
      ..moveTo(shoulderAnchor.dx, shoulderAnchor.dy)
      ..lineTo(elbow.dx, elbow.dy)
      ..lineTo(wrist.dx, wrist.dy);
    canvas.drawPath(sleevePath, armOutline);
    canvas.drawPath(sleevePath, armPaint);

    _paintOpenPalmHand(
      canvas: canvas,
      wrist: wrist,
      presentProgress: presentProgress,
      pointToShelves: !hasActiveReadings,
    );

    // Bushy white hair silhouette
    final hairPath = Path()
      ..moveTo(headCenter.dx - headRadius * 0.9, headCenter.dy + 6)
      ..quadraticBezierTo(headCenter.dx - headRadius * 1.48, headCenter.dy + 2,
          headCenter.dx - headRadius * 1.25, headCenter.dy - headRadius * 0.45)
      ..quadraticBezierTo(
          headCenter.dx - headRadius * 1.42,
          headCenter.dy - headRadius * 0.92,
          headCenter.dx - headRadius * 0.72,
          headCenter.dy - headRadius * 0.96)
      ..quadraticBezierTo(headCenter.dx, headCenter.dy - headRadius * 1.38,
          headCenter.dx + headRadius * 0.72, headCenter.dy - headRadius * 0.96)
      ..quadraticBezierTo(
          headCenter.dx + headRadius * 1.42,
          headCenter.dy - headRadius * 0.92,
          headCenter.dx + headRadius * 1.25,
          headCenter.dy - headRadius * 0.45)
      ..quadraticBezierTo(headCenter.dx + headRadius * 1.48, headCenter.dy + 2,
          headCenter.dx + headRadius * 0.9, headCenter.dy + 6)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = const Color(0xFFF3EFE8));
    canvas.drawPath(hairPath, ink..strokeWidth = 1.5);

    // Warm skin face
    final skin = Paint()..color = const Color(0xFFE9BF9B);
    final headRect = Rect.fromCenter(
      center: headCenter,
      width: headRadius * 1.68,
      height: headRadius * 1.72,
    );
    canvas.drawOval(headRect, skin);
    canvas.drawOval(headRect, ink);

    final cheek = Paint()
      ..color = const Color(0xFFD98672).withValues(alpha: 0.28);
    canvas.drawCircle(
      Offset(headCenter.dx - 11, headCenter.dy + 4),
      4.0,
      cheek,
    );
    canvas.drawCircle(
      Offset(headCenter.dx + 11, headCenter.dy + 4),
      4.0,
      cheek,
    );

    final eyeY = headCenter.dy - 4;
    final pupilDx = -0.9 * presentProgress;
    final pupilDy = (hasActiveReadings ? 0.9 : -0.3) * presentProgress;
    for (final side in [-1.0, 1.0]) {
      final ex = headCenter.dx + side * 7.5;
      if (blink) {
        canvas.drawLine(
          Offset(ex - 3.5, eyeY),
          Offset(ex + 3.5, eyeY),
          ink..strokeWidth = 1.8,
        );
      } else {
        canvas.drawCircle(Offset(ex, eyeY), 4.0, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(ex, eyeY), 4.0, ink..strokeWidth = 1.2);
        canvas.drawCircle(
          Offset(ex + pupilDx, eyeY + pupilDy),
          2.0,
          Paint()..color = const Color(0xFF1F1915),
        );
      }

      final brow = Path()
        ..moveTo(ex - side * 5, eyeY - 6)
        ..quadraticBezierTo(ex, eyeY - 9.5, ex + side * 5, eyeY - 6.5);
      canvas.drawPath(
        brow,
        Paint()
          ..color = const Color(0xFFF4F1EB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(brow, ink..strokeWidth = 1.0);
    }

    final smile = Path()
      ..moveTo(headCenter.dx - 6, headCenter.dy + 10)
      ..quadraticBezierTo(headCenter.dx, headCenter.dy + 17, headCenter.dx + 6,
          headCenter.dy + 10)
      ..close();
    canvas.drawPath(smile, Paint()..color = const Color(0xFF8E3B2E));
    canvas.drawPath(smile, ink..strokeWidth = 1.2);

    final mustache = Path()
      ..moveTo(headCenter.dx, headCenter.dy + 5)
      ..quadraticBezierTo(headCenter.dx - 9, headCenter.dy + 4,
          headCenter.dx - 13, headCenter.dy + 9)
      ..quadraticBezierTo(headCenter.dx - 7, headCenter.dy + 12, headCenter.dx,
          headCenter.dy + 8.5)
      ..quadraticBezierTo(headCenter.dx + 7, headCenter.dy + 12,
          headCenter.dx + 13, headCenter.dy + 9)
      ..quadraticBezierTo(headCenter.dx + 9, headCenter.dy + 4, headCenter.dx,
          headCenter.dy + 5)
      ..close();
    canvas.drawPath(mustache, Paint()..color = const Color(0xFFF4F1EB));
    canvas.drawPath(mustache, ink..strokeWidth = 1.2);

    if (avatarConfig.glasses != CuratorGlassesStyle.none) {
      final gPaint = Paint()
        ..color = const Color(0xFF2B2118)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawCircle(Offset(headCenter.dx - 7.5, eyeY), 5.2, gPaint);
      if (avatarConfig.glasses != CuratorGlassesStyle.monocle) {
        canvas.drawCircle(Offset(headCenter.dx + 7.5, eyeY), 5.2, gPaint);
        canvas.drawLine(
          Offset(headCenter.dx - 2.3, eyeY),
          Offset(headCenter.dx + 2.3, eyeY),
          gPaint,
        );
      }
    }
    if (avatarConfig.hat == CuratorHatStyle.beret) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(headCenter.dx - 3, headCenter.dy - 24),
          width: 34,
          height: 13,
        ),
        Paint()..color = sweaterColor,
      );
    }
  }

  void _paintOpenPalmHand({
    required Canvas canvas,
    required Offset wrist,
    required double presentProgress,
    required bool pointToShelves,
  }) {
    final skin = Paint()..color = const Color(0xFFE9BF9B);
    final palmShade = Paint()..color = const Color(0xFFD5A37B);
    final outline = Paint()
      ..color = const Color(0xFF2B2118)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(wrist.dx, wrist.dy);
    canvas.rotate((pointToShelves ? 0.36 : -0.18) * presentProgress);

    final palmRect = Rect.fromCenter(
      center: const Offset(-10, -2),
      width: 22,
      height: 11,
    );
    canvas.drawOval(palmRect, skin);
    canvas.drawArc(
      palmRect,
      0.15,
      math.pi - 0.3,
      false,
      palmShade
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas.drawOval(palmRect, outline);

    final thumb = Path()
      ..moveTo(-4, -5)
      ..quadraticBezierTo(-8, -13, -13, -12)
      ..quadraticBezierTo(-15, -9, -10, -5);
    canvas.drawPath(thumb, skin);
    canvas.drawPath(thumb, outline);

    for (var i = 0; i < 4; i++) {
      final dy = -3.0 + i * 2.2;
      final tipX = -24.5 + (i == 0 || i == 3 ? 2.5 : 0.0);
      final tipY = dy - 3.2;
      final finger = Path()
        ..moveTo(-18, dy)
        ..quadraticBezierTo(-22, dy - 1.5, tipX, tipY);
      canvas.drawPath(
        finger,
        Paint()
          ..color = const Color(0xFFE9BF9B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(finger, outline);
    }

    canvas.restore();
  }

  void _paintDeskSurfaceProps(
    Canvas canvas,
    double w,
    double h,
    double deskTopY,
  ) {
    final deskRect = Rect.fromLTWH(0, deskTopY, w, h - deskTopY);
    canvas.drawRect(
      deskRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA8764E), Color(0xFF7D5231), Color(0xFF5D3A1F)],
        ).createShader(deskRect),
    );
    canvas.drawLine(
      Offset(0, deskTopY),
      Offset(w, deskTopY),
      Paint()
        ..color = const Color(0xFFD5A97C).withValues(alpha: 0.78)
        ..strokeWidth = 1.6,
    );

    // Subtle woodgrain lines across reading tabletop
    final grainPaint = Paint()
      ..color = const Color(0xFF4C2E17).withValues(alpha: 0.20)
      ..strokeWidth = 1.0;
    for (final ratio in [0.32, 0.64, 0.86]) {
      final y = deskTopY + (h - deskTopY) * ratio;
      canvas.drawLine(Offset(14, y), Offset(w - 14, y), grainPaint);
    }

    // Left tabletop: classic fountain pen + two highlighters (marca-textos)
    _paintPensAndHighlighters(canvas, w, deskTopY);

    // Right tabletop: brass pen cup holding extra pen & highlighter
    _paintDeskPenCup(canvas, w * 0.88, deskTopY + 18);

    // Center-left tabletop in front of reader: started books (or reading pad)
    if (hasActiveReadings) {
      final primaryColor = inProgressBooks.isNotEmpty
          ? BookshelfMetrics.parseHexColor(
              inProgressBooks.first.book.spineColorHex,
            )
          : const Color(0xFF7C3238);
      _paintOpenDeskBook(
        canvas: canvas,
        center: Offset(w * 0.44, deskTopY + 21),
        coverColor: primaryColor,
      );

      // Up to two stacked side volumes for additional started books
      if (inProgressBooks.length > 1) {
        final secondColor = BookshelfMetrics.parseHexColor(
          inProgressBooks[1].book.spineColorHex,
        );
        _paintClosedDeskVolume(
          canvas: canvas,
          rect: Rect.fromLTWH(w * 0.59, deskTopY + 19, 44, 12),
          color: secondColor,
        );
      }
      if (inProgressBooks.length > 2) {
        final thirdColor = BookshelfMetrics.parseHexColor(
          inProgressBooks[2].book.spineColorHex,
        );
        _paintClosedDeskVolume(
          canvas: canvas,
          rect: Rect.fromLTWH(w * 0.61, deskTopY + 10, 40, 10),
          color: thirdColor,
        );
      }
    } else {
      _paintWaitingReadingPad(
        canvas: canvas,
        center: Offset(w * 0.44, deskTopY + 21),
      );
    }
  }

  void _paintPensAndHighlighters(
    Canvas canvas,
    double w,
    double deskTopY,
  ) {
    final outline = Paint()
      ..color = const Color(0xFF23150B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // 1. Yellow highlighter (marca-texto amarelo)
    canvas.save();
    canvas.translate(w * 0.14, deskTopY + 18);
    canvas.rotate(-0.24);
    final yellowBody = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-18, -3.8, 30, 7.6),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(yellowBody, Paint()..color = const Color(0xFFF2C94C));
    canvas.drawRRect(yellowBody, outline);
    canvas.drawRect(
      const Rect.fromLTWH(7, -3.5, 5, 7.0),
      Paint()..color = const Color(0xFF2B2118),
    );
    canvas.restore();

    // 2. Mint-teal highlighter (marca-texto verde-água)
    canvas.save();
    canvas.translate(w * 0.17, deskTopY + 29);
    canvas.rotate(-0.08);
    final mintBody = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-18, -3.6, 29, 7.2),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(mintBody, Paint()..color = const Color(0xFF66BFA6));
    canvas.drawRRect(mintBody, outline);
    canvas.drawRect(
      const Rect.fromLTWH(6, -3.3, 5, 6.6),
      Paint()..color = const Color(0xFF2B2118),
    );
    canvas.restore();

    // 3. Classic dark fountain pen with golden nib (caneta)
    canvas.save();
    canvas.translate(w * 0.26, deskTopY + 23);
    canvas.rotate(0.28);
    final penBody = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-16, -2.2, 26, 4.4),
      const Radius.circular(2.0),
    );
    canvas.drawRRect(penBody, Paint()..color = const Color(0xFF2E221B));
    canvas.drawRRect(penBody, outline);
    final nib = Path()
      ..moveTo(10, -2.0)
      ..lineTo(16, 0)
      ..lineTo(10, 2.0)
      ..close();
    canvas.drawPath(nib, Paint()..color = const Color(0xFFE0B873));
    canvas.restore();
  }

  void _paintDeskPenCup(Canvas canvas, double cx, double baseY) {
    final outline = Paint()
      ..color = const Color(0xFF23150B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // Upright pen & highlighter inside cup
    canvas.save();
    canvas.translate(cx - 4, baseY - 12);
    canvas.rotate(-0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-2.2, -16, 4.4, 18),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFFF2C94C),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(cx + 4, baseY - 12);
    canvas.rotate(0.22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-1.8, -17, 3.6, 18),
        const Radius.circular(1.4),
      ),
      Paint()..color = const Color(0xFF2C4364),
    );
    canvas.restore();

    final cupRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, baseY - 5), width: 18, height: 18),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(cupRect, Paint()..color = const Color(0xFF8C5A2B));
    canvas.drawRRect(cupRect, outline);
  }

  void _paintOpenDeskBook({
    required Canvas canvas,
    required Offset center,
    required Color coverColor,
  }) {
    final outline = Paint()
      ..color = const Color(0xFF23150B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final coverRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 78, height: 28),
      const Radius.circular(3),
    );
    canvas.drawRRect(coverRect.shift(const Offset(0, 2)),
        Paint()..color = Colors.black.withValues(alpha: 0.25));
    canvas.drawRRect(coverRect, Paint()..color = coverColor);
    canvas.drawRRect(coverRect, outline);

    // Cream left and right open pages
    final leftPage = Rect.fromLTWH(
      center.dx - 35,
      center.dy - 11,
      34,
      21,
    );
    final rightPage = Rect.fromLTWH(
      center.dx + 1,
      center.dy - 11,
      34,
      21,
    );
    final cream = Paint()..color = const Color(0xFFFBF5E6);
    canvas.drawRect(leftPage, cream);
    canvas.drawRect(rightPage, cream);
    canvas.drawLine(
      Offset(center.dx, center.dy - 11),
      Offset(center.dx, center.dy + 10),
      Paint()
        ..color = const Color(0xFFB5A185)
        ..strokeWidth = 1.3,
    );

    final textLine = Paint()
      ..color = const Color(0xFF6B5B4B).withValues(alpha: 0.45)
      ..strokeWidth = 1.1;
    for (var i = 0; i < 4; i++) {
      final ly = center.dy - 7 + i * 4.2;
      canvas.drawLine(
        Offset(leftPage.left + 4, ly),
        Offset(leftPage.right - 4, ly),
        textLine,
      );
      canvas.drawLine(
        Offset(rightPage.left + 4, ly),
        Offset(rightPage.right - 4, ly),
        textLine,
      );
    }

    // Highlighted excerpt line + draped red ribbon bookmark
    canvas.drawRect(
      Rect.fromLTWH(rightPage.left + 4, center.dy - 4, 22, 3),
      Paint()..color = const Color(0xFFF2C94C).withValues(alpha: 0.72),
    );
    final ribbon = Path()
      ..moveTo(center.dx + 11, center.dy - 11)
      ..lineTo(center.dx + 15, center.dy - 11)
      ..lineTo(center.dx + 15, center.dy + 17)
      ..lineTo(center.dx + 13, center.dy + 14)
      ..lineTo(center.dx + 11, center.dy + 17)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = AppPalettes.ribbonRed);
  }

  void _paintClosedDeskVolume({
    required Canvas canvas,
    required Rect rect,
    required Color color,
  }) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(2.5));
    canvas.drawRRect(rr, Paint()..color = color);
    canvas.drawRect(
      Rect.fromLTWH(rect.left + 4, rect.top + 2.5, rect.width - 8, 4.5),
      Paint()..color = const Color(0xFFFBF5E6),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..color = const Color(0xFF23150B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  void _paintWaitingReadingPad({
    required Canvas canvas,
    required Offset center,
  }) {
    final pad = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 64, height: 22),
      const Radius.circular(3),
    );
    canvas.drawRRect(pad, Paint()..color = const Color(0xFFF6EFE2));
    canvas.drawRRect(
      pad,
      Paint()
        ..color = const Color(0xFF6B4E35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    final line = Paint()
      ..color = const Color(0xFF8C745D).withValues(alpha: 0.35)
      ..strokeWidth = 1.0;
    for (var i = -1; i <= 1; i++) {
      final ly = center.dy + i * 4.5;
      canvas.drawLine(
        Offset(center.dx - 24, ly),
        Offset(center.dx + 24, ly),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DeskStagePainter oldDelegate) {
    return oldDelegate.presentProgress != presentProgress ||
        oldDelegate.idlePhase != idlePhase ||
        oldDelegate.avatarConfig != avatarConfig ||
        oldDelegate.collectionBooks != collectionBooks ||
        oldDelegate.inProgressBooks != inProgressBooks ||
        oldDelegate.hasActiveReadings != hasActiveReadings;
  }
}

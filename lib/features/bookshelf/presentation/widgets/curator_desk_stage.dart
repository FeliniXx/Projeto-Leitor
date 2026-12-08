import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/daos/books_dao.dart';
import '../../../curator_search/domain/curator_avatar_config.dart';
import '../../../curator_search/domain/wake_word_engine.dart';
import '../../../curator_search/presentation/widgets/curator_avatar_widget.dart';
import '../../domain/bookshelf_metrics.dart';

/// Illustrated library scene behind the Reading Desk featuring:
/// 1. Background wooden shelves populated with the user's real loaded books
///    (`collectionBooks`) plus warm window light.
/// 2. The animated Librarian curator behind the desk presenting the reader's
///    active books with an open, upward-facing palm (welcoming cordial gesture).
/// 3. Seamless walnut desk ledge connecting into the active reading cards below.
class CuratorDeskStage extends StatefulWidget {
  const CuratorDeskStage({
    super.key,
    required this.collectionBooks,
    required this.avatarConfig,
    required this.wakeWordEnabled,
    required this.wakeWordState,
    required this.triggerPresentation,
    required this.activeReadingCount,
    required this.onActivateCurator,
  });

  final List<BookWithProgress> collectionBooks;
  final CuratorAvatarConfig avatarConfig;
  final bool wakeWordEnabled;
  final WakeWordState wakeWordState;
  final bool triggerPresentation;
  final int activeReadingCount;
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
      value: widget.triggerPresentation ? 0.0 : 0.0,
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

  @override
  Widget build(BuildContext context) {
    final isListening =
        widget.wakeWordEnabled && widget.wakeWordState == WakeWordState.listening;
    final greeting = widget.activeReadingCount > 0
        ? 'Suas leituras estão aqui na mesa!'
        : 'Escolha um livro nas prateleiras!';

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 164),
        child: SizedBox(
          height: 168,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: Listenable.merge([_presentController, _idleController]),
                builder: (context, _) {
                  final present = Curves.easeOutCubic.transform(
                    _presentController.value,
                  );
                  return CustomPaint(
                    painter: _DeskStagePainter(
                      collectionBooks: widget.collectionBooks,
                      avatarConfig: widget.avatarConfig,
                      presentProgress: present,
                      idlePhase: _idleController.value,
                    ),
                  );
                },
              ),

              // Non-librarian custom avatar fallback centered nicely behind desk
              if (widget.avatarConfig.body != CuratorBodyStyle.librarian)
                Align(
                  alignment: const Alignment(0.32, 0.35),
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
                    color: const Color(0xFF28180E).withValues(alpha: 0.78),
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
                            widget.activeReadingCount == 0
                                ? 'Nenhum livro em andamento'
                                : '${widget.activeReadingCount} '
                                    '${widget.activeReadingCount == 1 ? 'leitura ativa' : 'leituras ativas'}',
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
                top: 58,
                child: InkWell(
                  key: const ValueKey('curator-activate-button'),
                  onTap: widget.onActivateCurator,
                  borderRadius: BorderRadius.circular(14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        constraints: const BoxConstraints(maxWidth: 184),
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
                                fontSize: 10.8,
                                height: 1.22,
                                fontWeight: FontWeight.w600,
                                color: AppPalettes.inkPrimary
                                    .withValues(alpha: 0.86),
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
    required this.avatarConfig,
    required this.presentProgress,
    required this.idlePhase,
  });

  final List<BookWithProgress> collectionBooks;
  final CuratorAvatarConfig avatarConfig;
  final double presentProgress;
  final double idlePhase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final deskTopY = h - 16.0;

    // 1. Warm interior wall + right sunlit library window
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

    // 2. Illustrated Librarian presenter behind the wooden desk
    if (avatarConfig.body == CuratorBodyStyle.librarian) {
      _paintCordialLibrarian(canvas, w, deskTopY);
    }

    // 3. Foreground beveled walnut desk top edge
    final deskRect = Rect.fromLTWH(0, deskTopY, w, h - deskTopY);
    canvas.drawRect(
      deskRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA06E47), Color(0xFF7B502F), Color(0xFF5D3A1F)],
        ).createShader(deskRect),
    );
    canvas.drawLine(
      Offset(0, deskTopY),
      Offset(w, deskTopY),
      Paint()
        ..color = const Color(0xFFD5A97C).withValues(alpha: 0.75)
        ..strokeWidth = 1.6,
    );
  }

  void _paintWindowAndGlobe(Canvas canvas, double w, double deskTopY) {
    final winLeft = w * 0.74;
    final winRect = Rect.fromLTWH(winLeft, 8, w * 0.22, deskTopY * 0.68);
    // Window frame & panes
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
    // Mullions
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

    // Diagonal golden morning light beam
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

    // Small antique globe on side table right of Librarian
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

    // Vertical bookcase divider
    final midX = caseRect.left + caseRect.width * 0.52;
    canvas.drawLine(
      Offset(midX, caseRect.top),
      Offset(midX, caseRect.bottom),
      Paint()
        ..color = const Color(0xFF5D3A24)
        ..strokeWidth = 4,
    );

    // Two shelf rows populated strictly with the user's loaded books
    final rowYs = [deskTopY * 0.44, deskTopY * 0.86];
    for (var rowIdx = 0; rowIdx < rowYs.length; rowIdx++) {
      final shelfY = rowYs[rowIdx];
      canvas.drawRect(
        Rect.fromLTWH(caseRect.left, shelfY, caseRect.width, 6),
        Paint()..color = const Color(0xFF6B4429),
      );

      if (collectionBooks.isEmpty) continue;

      // Distribute user's real books across the two shelf rows cleanly
      final startIdx = rowIdx == 0 ? 0 : (collectionBooks.length / 2).ceil();
      final endIdx = rowIdx == 0
          ? (collectionBooks.length / 2).ceil().clamp(0, collectionBooks.length)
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

        final color = BookshelfMetrics.parseHexColor(item.book.spineColorHex);
        final r = Rect.fromLTWH(cursorX, shelfY - spineH, spineW, spineH);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(1.5)),
          Paint()..color = color,
        );
        // Spine gold band + right edge shade
        canvas.drawRect(
          Rect.fromLTWH(r.left + 1.5, r.top + 5, r.width - 3, 2),
          Paint()..color = const Color(0xFFE0B873).withValues(alpha: 0.72),
        );
        canvas.drawRect(
          Rect.fromLTWH(r.right - 2.5, r.top, 2.5, r.height),
          Paint()..color = Colors.black.withValues(alpha: 0.20),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(1.5)),
          Paint()
            ..color = const Color(0xFF1F120A).withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8,
        );
        cursorX += spineW + 2.5;
      }
    }
  }

  void _paintCordialLibrarian(Canvas canvas, double w, double deskTopY) {
    final bob = math.sin(idlePhase * math.pi * 2) * 1.6;
    final blink = idlePhase > 0.93;

    // Position the Librarian right-of-center so speech bubble sits cleanly on left
    final cx = w * 0.67;
    final shoulderY = deskTopY - 40.0 + bob;
    final headCenter = Offset(cx, deskTopY - 82.0 + bob);
    const headRadius = 25.0;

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

    // Animated welcoming RIGHT ARM extending toward desk with OPEN PALM UPWARD
    final shoulderAnchor = Offset(cx - 34, shoulderY + 8);
    final restElbow = Offset(cx - 44, deskTopY - 12);
    final activeElbow = Offset(cx - 60, deskTopY - 16);
    final elbow = Offset.lerp(restElbow, activeElbow, presentProgress)!;

    final restWrist = Offset(cx - 42, deskTopY - 4);
    final activeWrist = Offset(cx - 88, deskTopY - 18);
    final wrist = Offset.lerp(restWrist, activeWrist, presentProgress)!;

    // Sweater sleeve + ribbed cuff
    final armPaint = Paint()
      ..color = sweaterColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final armOutline = Paint()
      ..color = const Color(0xFF2B2118)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 19.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final sleevePath = Path()
      ..moveTo(shoulderAnchor.dx, shoulderAnchor.dy)
      ..lineTo(elbow.dx, elbow.dy)
      ..lineTo(wrist.dx, wrist.dy);
    canvas.drawPath(sleevePath, armOutline);
    canvas.drawPath(sleevePath, armPaint);

    // Cordial open hand (palm facing UPWARD, gentle cupped fingers welcoming reader)
    _paintOpenPalmUpwardHand(canvas, wrist, presentProgress);

    // Bushy white hair back silhouette
    final hairPath = Path()
      ..moveTo(headCenter.dx - headRadius * 0.9, headCenter.dy + 6)
      ..quadraticBezierTo(headCenter.dx - headRadius * 1.48, headCenter.dy + 2,
          headCenter.dx - headRadius * 1.25, headCenter.dy - headRadius * 0.45)
      ..quadraticBezierTo(headCenter.dx - headRadius * 1.42, headCenter.dy - headRadius * 0.92,
          headCenter.dx - headRadius * 0.72, headCenter.dy - headRadius * 0.96)
      ..quadraticBezierTo(headCenter.dx, headCenter.dy - headRadius * 1.38,
          headCenter.dx + headRadius * 0.72, headCenter.dy - headRadius * 0.96)
      ..quadraticBezierTo(headCenter.dx + headRadius * 1.42, headCenter.dy - headRadius * 0.92,
          headCenter.dx + headRadius * 1.25, headCenter.dy - headRadius * 0.45)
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

    // Rosy cheeks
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

    // Cordial eyes (tilted gently toward the left/desk)
    final eyeY = headCenter.dy - 4;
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
          Offset(ex - 0.8 * presentProgress, eyeY),
          2.0,
          Paint()..color = const Color(0xFF1F1915),
        );
      }

      // Friendly white eyebrows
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

    // Welcoming smile + bushy white mustache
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
      ..quadraticBezierTo(headCenter.dx - 7, headCenter.dy + 12,
          headCenter.dx, headCenter.dy + 8.5)
      ..quadraticBezierTo(headCenter.dx + 7, headCenter.dy + 12,
          headCenter.dx + 13, headCenter.dy + 9)
      ..quadraticBezierTo(headCenter.dx + 9, headCenter.dy + 4,
          headCenter.dx, headCenter.dy + 5)
      ..close();
    canvas.drawPath(mustache, Paint()..color = const Color(0xFFF4F1EB));
    canvas.drawPath(mustache, ink..strokeWidth = 1.2);

    // Optional customized glasses or hat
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

  void _paintOpenPalmUpwardHand(
    Canvas canvas,
    Offset wrist,
    double presentProgress,
  ) {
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
    // Gentle outward upward rotation as arm presents the books on the desk
    canvas.rotate(-0.18 * presentProgress);

    // Open palm base oriented upward (cupped horizontal oval facing sky)
    final palmRect = Rect.fromCenter(
      center: const Offset(-10, -2),
      width: 22,
      height: 11,
    );
    canvas.drawOval(palmRect, skin);
    // Lower edge warmth shade showing palm faces UPWARD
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

    // Thumb lifted warmly on upper side
    final thumb = Path()
      ..moveTo(-4, -5)
      ..quadraticBezierTo(-8, -13, -13, -12)
      ..quadraticBezierTo(-15, -9, -10, -5);
    canvas.drawPath(thumb, skin);
    canvas.drawPath(thumb, outline);

    // Four gentle welcoming fingers curving upward/outward on left edge of palm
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

  @override
  bool shouldRepaint(covariant _DeskStagePainter oldDelegate) {
    return oldDelegate.presentProgress != presentProgress ||
        oldDelegate.idlePhase != idlePhase ||
        oldDelegate.avatarConfig != avatarConfig ||
        oldDelegate.collectionBooks != collectionBooks;
  }
}

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../domain/reception_scene.dart';
import 'live_light.dart';

/// Mutes colours into the aged, warm wood of the painted bookcases, so what
/// is drawn on the shelves belongs to the painting instead of standing out.
const ColorFilter sceneTone = ColorFilter.matrix(<double>[
  0.4003,
  0.3812,
  0.0385,
  0.0000,
  0.0000,
  0.0952,
  0.5613,
  0.0323,
  0.0000,
  0.0000,
  0.0725,
  0.2440,
  0.2083,
  0.0000,
  0.0000,
  0.0000,
  0.0000,
  0.0000,
  1.0000,
  0.0000
]);

/// Where the lamp of a [BookendStyle.nook] shines in [box], or null for the
/// styles that hold no light.
Rect? bookendLightIn(Rect box, BookendStyle style,
    {required bool booksOnRight}) {
  if (style != BookendStyle.nook) return null;
  final w = box.width;
  final h = box.height;
  // Mirrors _nook: frame, then the opening inside it.
  final inset = 0.92 * w * 0.12;
  final innerLeft = 0.08 * w + inset;
  final innerWidth = 0.92 * w - 2 * inset;
  final innerTop = 0.04 * h + inset;
  final innerHeight = 0.92 * h - 2 * inset;
  var x = innerLeft + innerWidth / 2;
  if (!booksOnRight) x = w - x;
  final centre = Offset(box.left + x, box.top + innerTop + innerHeight * 0.3);
  return Rect.fromCircle(center: centre, radius: innerWidth * 0.75);
}

/// A sculpted bookend holding up the books on a shelf, in the tone of the
/// painted wood, its light (if it has one) alive.
class BookendArt extends StatelessWidget {
  const BookendArt({
    super.key,
    required this.style,
    required this.booksOnRight,
  });

  final BookendStyle style;

  /// Which side the books lean on: the figure faces away from them.
  final bool booksOnRight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final light = bookendLightIn(
          Offset.zero & constraints.biggest,
          style,
          booksOnRight: booksOnRight,
        );
        return Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            ColorFiltered(
              colorFilter: sceneTone,
              child: CustomPaint(
                painter:
                    _BookendPainter(style: style, booksOnRight: booksOnRight),
              ),
            ),
            if (light != null)
              Positioned.fromRect(rect: light, child: const LiveLight()),
          ],
        );
      },
    );
  }
}

class _BookendPainter extends CustomPainter {
  const _BookendPainter({required this.style, required this.booksOnRight});

  final BookendStyle style;
  final bool booksOnRight;

  @override
  void paint(Canvas canvas, Size size) =>
      paintBookend(canvas, Offset.zero & size, style,
          booksOnRight: booksOnRight);

  @override
  bool shouldRepaint(covariant _BookendPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.booksOnRight != booksOnRight;
}

/// Paints a bookend of [style] in [box]. Drawn with the books on its right;
/// mirrored when they are on its left.
void paintBookend(
  Canvas canvas,
  Rect box,
  BookendStyle style, {
  required bool booksOnRight,
}) {
  canvas.save();
  canvas.translate(box.left, box.top);
  if (!booksOnRight) {
    canvas.translate(box.width, 0);
    canvas.scale(-1, 1);
  }
  final size = box.size;
  // Contact shadow on the board.
  canvas.drawOval(
    Rect.fromLTWH(-size.width * 0.05, size.height * 0.93, size.width * 1.1,
        size.height * 0.08),
    Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.05),
  );
  switch (style) {
    case BookendStyle.reader:
      _reader(canvas, size);
    case BookendStyle.thinker:
      _thinker(canvas, size);
    case BookendStyle.nook:
      _nook(canvas, size);
    case BookendStyle.arch:
      _arch(canvas, size);
  }
  canvas.restore();
}

Paint _material(Size size, List<Color> colors) => Paint()
  ..shader = ui.Gradient.linear(
    Offset.zero,
    Offset(size.width, size.height * 0.4),
    colors,
  );

/// A rounded limb from [a] to [b].
void _limb(Canvas canvas, Offset a, Offset b, double thickness, Paint paint) {
  canvas.drawLine(
    a,
    b,
    Paint()
      ..shader = paint.shader
      ..color = paint.color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round,
  );
}

/// Plate the books lean against, with the foot that slides under them.
void _slab(Canvas canvas, Size size, Paint paint) {
  final w = size.width;
  final h = size.height;
  canvas.drawRRect(
    RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.84, h * 0.02, w * 0.16, h * 0.93),
      topLeft: Radius.circular(w * 0.06),
      topRight: Radius.circular(w * 0.02),
    ),
    paint,
  );
  canvas.drawRect(Rect.fromLTWH(0, h * 0.92, w, h * 0.06), paint);
}

/// White ceramic figure sitting with its back to the books, reading.
void _reader(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  Offset p(double x, double y) => Offset(w * x, h * y);
  final ceramic = _material(size, const [Color(0xFFFBF8F2), Color(0xFFD3CABB)]);
  _slab(canvas, size, ceramic);
  final shade = _material(size, const [Color(0xFFE9E3D8), Color(0xFFBFB5A5)]);
  // Far leg first, in shade.
  _limb(canvas, p(0.72, 0.8), p(0.38, 0.62), w * 0.15, shade);
  _limb(canvas, p(0.38, 0.62), p(0.3, 0.9), w * 0.12, shade);
  // Torso against the plate, head bent over the book.
  _limb(canvas, p(0.72, 0.82), p(0.73, 0.44), w * 0.22, ceramic);
  canvas.drawCircle(p(0.63, 0.31), w * 0.12, ceramic);
  // Near leg and arms.
  _limb(canvas, p(0.7, 0.82), p(0.3, 0.6), w * 0.16, ceramic);
  _limb(canvas, p(0.3, 0.6), p(0.2, 0.9), w * 0.13, ceramic);
  _limb(canvas, p(0.72, 0.48), p(0.4, 0.53), w * 0.09, ceramic);
  // The open book, resting on the knees.
  final book = Paint()..color = const Color(0xFF3B3631);
  canvas.drawPath(
    Path()
      ..moveTo(w * 0.24, h * 0.5)
      ..lineTo(w * 0.36, h * 0.47)
      ..lineTo(w * 0.48, h * 0.5)
      ..lineTo(w * 0.47, h * 0.55)
      ..lineTo(w * 0.36, h * 0.52)
      ..lineTo(w * 0.25, h * 0.55)
      ..close(),
    book,
  );
}

/// Bronze thinker seated on a block, chin on hand.
void _thinker(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  Offset p(double x, double y) => Offset(w * x, h * y);
  final bronze = _material(size, const [Color(0xFFC08A4A), Color(0xFF4A2C14)]);
  final dark = _material(size, const [Color(0xFF8E6234), Color(0xFF34200E)]);
  _slab(canvas, size, dark);
  // The block he sits on.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.38, h * 0.64, w * 0.48, h * 0.29),
      Radius.circular(w * 0.04),
    ),
    dark,
  );
  _limb(canvas, p(0.62, 0.64), p(0.26, 0.6), w * 0.16, dark);
  _limb(canvas, p(0.26, 0.6), p(0.26, 0.9), w * 0.12, dark);
  _limb(canvas, p(0.64, 0.64), p(0.44, 0.36), w * 0.22, bronze);
  canvas.drawCircle(p(0.34, 0.26), w * 0.11, bronze);
  _limb(canvas, p(0.6, 0.66), p(0.2, 0.62), w * 0.17, bronze);
  _limb(canvas, p(0.2, 0.62), p(0.17, 0.91), w * 0.13, bronze);
  // Elbow on the knee, hand under the chin.
  _limb(canvas, p(0.46, 0.4), p(0.22, 0.56), w * 0.1, bronze);
  _limb(canvas, p(0.22, 0.56), p(0.3, 0.33), w * 0.09, bronze);
  // A highlight down the back.
  canvas.drawLine(
    p(0.58, 0.6),
    p(0.47, 0.4),
    Paint()
      ..color = const Color(0x55FFE1A8)
      ..strokeWidth = w * 0.03
      ..strokeCap = StrokeCap.round,
  );
}

/// A book nook: a lit little alley behind an arched front, the size of a
/// book standing in the row.
void _nook(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  final frame = Rect.fromLTWH(w * 0.08, h * 0.04, w * 0.92, h * 0.92);
  final arch = Path()
    ..moveTo(frame.left, frame.bottom)
    ..lineTo(frame.left, frame.top + frame.width * 0.5)
    ..arcToPoint(
      Offset(frame.right, frame.top + frame.width * 0.5),
      radius: Radius.circular(frame.width * 0.5),
    )
    ..lineTo(frame.right, frame.bottom)
    ..close();
  canvas.drawPath(
    arch,
    _material(size, const [Color(0xFF7A5232), Color(0xFF3A2414)]),
  );
  final inner = frame.deflate(frame.width * 0.12);
  final opening = Path()
    ..moveTo(inner.left, inner.bottom)
    ..lineTo(inner.left, inner.top + inner.width * 0.5)
    ..arcToPoint(
      Offset(inner.right, inner.top + inner.width * 0.5),
      radius: Radius.circular(inner.width * 0.5),
    )
    ..lineTo(inner.right, inner.bottom)
    ..close();
  canvas.save();
  canvas.clipPath(opening);
  canvas.drawRect(
    inner,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(inner.center.dx, inner.top + inner.height * 0.35),
        inner.height * 0.8,
        const [Color(0xFFFFE3A0), Color(0xFFD98A3A), Color(0xFF5A2E14)],
        const [0, 0.45, 1],
      ),
  );
  // The alley runs back to a small far wall.
  final far = Rect.fromCenter(
    center: Offset(inner.center.dx, inner.top + inner.height * 0.45),
    width: inner.width * 0.36,
    height: inner.height * 0.4,
  );
  final walls = Paint()
    ..color = const Color(0x99482816)
    ..strokeWidth = math.max(0.6, w * 0.025);
  for (final (a, b) in [
    (inner.bottomLeft, far.bottomLeft),
    (inner.bottomRight, far.bottomRight),
    (Offset(inner.left, inner.top + inner.height * 0.2), far.topLeft),
    (Offset(inner.right, inner.top + inner.height * 0.2), far.topRight),
  ]) {
    canvas.drawLine(a, b, walls);
  }
  canvas.drawRect(far, Paint()..color = const Color(0x55FFF2C8));
  // Tiny shelves of books along the left wall.
  const bookColors = [Color(0xFF8E2B22), Color(0xFF2F5D45), Color(0xFF2B4C7E)];
  for (var row = 0; row < 3; row++) {
    final y = inner.top + inner.height * (0.4 + row * 0.18);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          inner.left + inner.width * (0.04 + i * 0.07),
          y - inner.height * 0.08,
          inner.width * 0.05,
          inner.height * 0.08,
        ),
        Paint()..color = bookColors[(row + i) % bookColors.length],
      );
    }
  }
  // A hanging lamp.
  final lamp = Offset(inner.center.dx, inner.top + inner.height * 0.3);
  canvas.drawCircle(
    lamp,
    inner.width * 0.22,
    Paint()
      ..shader = ui.Gradient.radial(
        lamp,
        inner.width * 0.22,
        const [Color(0xAAFFF6D0), Color(0x00FFF6D0)],
      ),
  );
  canvas.drawCircle(
    lamp,
    inner.width * 0.05,
    Paint()..color = const Color(0xFFFFF4C2),
  );
  canvas.restore();
}

/// Modern ceramic: a white arch beside a dark slab, with a red ball on top.
void _arch(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  final dark = _material(size, const [Color(0xFF3A3531), Color(0xFF151311)]);
  canvas.drawRRect(
    RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.62, h * 0.08, w * 0.38, h * 0.88),
      topLeft: Radius.circular(w * 0.19),
    ),
    dark,
  );
  final block = Rect.fromLTWH(w * 0.04, h * 0.36, w * 0.62, h * 0.6);
  final white = Path.combine(
    PathOperation.difference,
    Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          block,
          topLeft: Radius.circular(block.width * 0.5),
          topRight: Radius.circular(block.width * 0.5),
        ),
      ),
    Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(block.center.dx, block.bottom),
          radius: block.width * 0.24,
        ),
      ),
  );
  canvas.drawPath(
    white,
    _material(size, const [Color(0xFFFBF8F2), Color(0xFFD6CDBF)]),
  );
  canvas.drawCircle(
    Offset(w * 0.52, h * 0.3),
    w * 0.08,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(w * 0.5, h * 0.28),
        w * 0.1,
        const [Color(0xFFE8574C), Color(0xFF9E1F17)],
      ),
  );
}

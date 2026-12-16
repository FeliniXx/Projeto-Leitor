import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/features/reader/domain/page_fold_geometry.dart';

Offset _apply(List<double> m, Offset p) =>
    Offset(m[0] * p.dx + m[2] * p.dy + m[4], m[1] * p.dx + m[3] * p.dy + m[5]);

double _area(List<Offset> polygon) {
  var sum = 0.0;
  for (var i = 0; i < polygon.length; i++) {
    final a = polygon[i];
    final b = polygon[(i + 1) % polygon.length];
    sum += a.dx * b.dy - b.dx * a.dy;
  }
  return (sum / 2).abs();
}

void main() {
  const phone = Size(360, 740);
  const tablet = Size(1000, 700);

  test('a sheet at rest is flat and whole', () {
    final fold = PageFoldGeometry(size: phone, isDoublePage: false, turn: 0);
    expect(fold.isFolded, isFalse);
    expect(fold.flap, isEmpty);
    expect(_area(fold.flatPart), closeTo(360 * 740, 0.01));
  });

  test('the fold starts diagonal from the corner and straightens', () {
    final early = PageFoldGeometry(size: phone, isDoublePage: false, turn: 0.1);
    final late = PageFoldGeometry(size: phone, isDoublePage: false, turn: 0.9);
    double tilt(PageFoldGeometry f) => f.normal.dy.abs();
    expect(tilt(early), greaterThan(0.4));
    expect(tilt(late), lessThan(tilt(early)));
    // Lifted from the bottom corner by default: the flap rises from there.
    expect(early.liftedCorner.dy, lessThan(740));
  });

  test('the folded flap is the lifted part of the paper, no more', () {
    for (final turn in [0.1, 0.35, 0.6, 0.85]) {
      final fold = PageFoldGeometry(size: phone, isDoublePage: false, turn: turn);
      expect(
        _area(fold.flatPart) + _area(fold.uncoveredPart),
        closeTo(360 * 740, 0.5),
      );
      expect(_area(fold.flap), closeTo(_area(fold.uncoveredPart), 0.5));
      expect(fold.crease, hasLength(2));
    }
  });

  test('a top grab lifts the top corner', () {
    final fold = PageFoldGeometry(
      size: phone,
      isDoublePage: false,
      turn: 0.2,
      fromTopCorner: true,
    );
    expect(fold.corner, const Offset(360, 0));
    expect(fold.liftedCorner.dy, greaterThan(0));
  });

  test('in a spread only the outer sheet turns, hinged at the spine', () {
    final fold = PageFoldGeometry(size: tablet, isDoublePage: true, turn: 0.4);
    expect(fold.sheet, const Rect.fromLTWH(500, 0, 500, 700));
    for (final p in [...fold.flatPart, ...fold.uncoveredPart]) {
      expect(p.dx, greaterThanOrEqualTo(500 - 1e-6));
    }
  });

  test("the back of a spread's sheet lands exactly on the next left page", () {
    final done = PageFoldGeometry(size: tablet, isDoublePage: true, turn: 1);
    final m = done.flapContentTransform;
    expect(_apply(m, const Offset(120, 80)).dx, closeTo(120, 1e-6));
    expect(_apply(m, const Offset(120, 80)).dy, closeTo(80, 1e-6));
    expect(_area(done.flap), closeTo(500 * 700, 0.5));
    for (final p in done.flap) {
      expect(p.dx, lessThanOrEqualTo(500 + 1e-6));
    }
  });

  test('mid-turn, the next left page is drawn upright, not mirrored', () {
    final fold = PageFoldGeometry(size: tablet, isDoublePage: true, turn: 0.5);
    final m = fold.flapContentTransform;
    // Determinant +1: a rotation, so text on the flap reads normally.
    expect(m[0] * m[3] - m[1] * m[2], closeTo(1, 1e-9));
    // A single page's back is seen through the paper: mirrored.
    final single = PageFoldGeometry(size: phone, isDoublePage: false, turn: 0.5)
        .flapContentTransform;
    expect(single[0] * single[3] - single[1] * single[2], closeTo(-1, 1e-9));
  });

  test('the corner never pulls the paper beyond its width', () {
    final fold = PageFoldGeometry(
      size: phone,
      isDoublePage: false,
      turn: 0.5,
      dragOffsetY: -2000,
    );
    final hinge = Offset(0, fold.corner.dy);
    expect((fold.liftedCorner - hinge).distance, lessThanOrEqualTo(360 + 1e-6));
  });
}

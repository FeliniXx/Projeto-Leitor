import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/books_dao.dart';
import '../../../curator_search/domain/curator_avatar_config.dart';
import '../../domain/bookshelf_metrics.dart';
import '../../domain/reception_scene.dart';
import 'book_cover_art.dart';
import 'bookend_art.dart';
import 'live_light.dart';

/// The painted reception that opens the library: the character at the desk
/// and the bookcases around, dressed with the user's own books.
///
/// Upright, the scene fills the height and slides sideways; lying down it
/// fits whole, so every bookcase shows at once. Each
/// shelf carries its real spines and a name plate on the board; unused
/// compartments get a small ornament. The books being read lie in a pile on
/// the desk; tapping it spreads them in front of the character, covers
/// turned to the reader.
class ReceptionSceneView extends StatefulWidget {
  const ReceptionSceneView({
    super.key,
    required this.state,
    required this.character,
    required this.slots,
    required this.readingBooks,
    required this.onOpenShelf,
    required this.onOpenBook,
    this.onBookActions,
    this.onImport,
    this.isImporting = false,
    this.onTapCharacter,
    this.onRenameShelf,
    this.shelfBookends = const {},
  });

  final ReceptionSceneState state;
  final CuratorCharacter character;
  final List<SceneShelfSlot> slots;
  final List<BookWithProgress> readingBooks;

  /// Called with where the artwork is on screen and the compartment tapped.
  final void Function(SceneShelfSlot slot, Rect artRect, Rect focus)
      onOpenShelf;
  final ValueChanged<BookWithProgress> onOpenBook;
  final ValueChanged<BookWithProgress>? onBookActions;
  final VoidCallback? onImport;
  final bool isImporting;
  final VoidCallback? onTapCharacter;

  /// Long-press on a shelf: its menu (name, bookends).
  final ValueChanged<Shelf>? onRenameShelf;

  /// Bookend style chosen per shelf id.
  final Map<String, String> shelfBookends;

  /// Most books spread on the desk at once.
  static const int maxSpread = 6;

  @override
  State<ReceptionSceneView> createState() => _ReceptionSceneViewState();
}

class _ReceptionSceneViewState extends State<ReceptionSceneView>
    with SingleTickerProviderStateMixin {
  final GlobalKey _contentKey = GlobalKey();
  final ScrollController _scroll = ScrollController();
  bool _placed = false;
  late final AnimationController _spread = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    reverseDuration: const Duration(milliseconds: 700),
  );

  bool get _spreadOpen => _spread.value > 0 || _spread.isAnimating;

  @override
  void didUpdateWidget(covariant ReceptionSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.readingBooks.isEmpty) _spread.value = 0;
  }

  @override
  void dispose() {
    _scroll.dispose();
    _spread.dispose();
    super.dispose();
  }

  void _openSpread() {
    if (widget.readingBooks.isEmpty) return;
    setState(() {});
    _spread.forward();
  }

  void _closeSpread() {
    _spread.reverse().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _openBook(BookWithProgress item) {
    _spread.value = 0;
    setState(() {});
    widget.onOpenBook(item);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_spreadOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _closeSpread();
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          const art = ReceptionScene.artSize;
          final screen = constraints.biggest;
          // Upright, the whole scene would be too small to read: it fills the
          // height and slides sideways. Lying down, it fits whole.
          final upright = screen.height > screen.width;
          final s = upright
              ? screen.height / art.height
              : math.min(screen.height / art.height, screen.width / art.width);
          final contentWidth = math.max(screen.width, art.width * s);
          final sceneRect = Rect.fromLTWH(
            (contentWidth - art.width * s) / 2,
            (screen.height - art.height * s) / 2,
            art.width * s,
            art.height * s,
          );
          if (!_placed) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _place(sceneRect, s, screen.width),
            );
          }
          final scrolled = _scroll.hasClients ? _scroll.offset : 0.0;
          Rect onScreen(Rect r) => Rect.fromLTWH(
                sceneRect.left + r.left * s,
                sceneRect.top + r.top * s,
                r.width * s,
                r.height * s,
              );

          final asset = ReceptionScene.artAsset(widget.character, widget.state);
          final slots = widget.slots;
          final dressings = [
            for (final slot in slots)
              ReceptionScene.dressShelf(
                slot.area,
                slot.books,
                style: BookendStyle.resolve(
                  slot.groups.first.shelf.id,
                  widget.shelfBookends,
                ),
              ),
          ];
          final decorations = [
            for (var i = slots.length;
                i < ReceptionScene.shelfAreas.length;
                i++)
              (ReceptionScene.shelfAreas[i], ReceptionScene.decorationFor(i)),
          ];
          final reading =
              widget.readingBooks.take(ReceptionSceneView.maxSpread).toList();
          final pile =
              ReceptionScene.pileRects(reading.length).map(onScreen).toList();
          final targets = _spreadTargets(
            reading.length,
            screen,
            sceneRect.shift(Offset(-scrolled, 0)),
            s,
          );
          final plateSize = (13 * s / 0.33).clamp(8.0, 12.0);

          return Stack(
            children: [
              // The art again, blurred, fills what the scene leaves free.
              Positioned.fill(
                key: const ValueKey('reception-scene'),
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: Image.asset(asset, fit: BoxFit.cover),
                ),
              ),
              const Positioned.fill(
                child: ColoredBox(color: Color(0x73000000)),
              ),
              Positioned.fill(
                child: ScrollConfiguration(
                  // The scene is dragged like a picture, with any pointer.
                  behavior: ScrollConfiguration.of(context).copyWith(
                    dragDevices: PointerDeviceKind.values.toSet(),
                    scrollbars: false,
                  ),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    physics: _spreadOpen
                        ? const NeverScrollableScrollPhysics()
                        : const ClampingScrollPhysics(),
                    child: SizedBox(
                      key: _contentKey,
                      width: contentWidth,
                      height: screen.height,
                      child: Stack(
                        children: [
                          Positioned.fromRect(
                            rect: sceneRect,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 500),
                              child: Image.asset(
                                asset,
                                key: ValueKey(asset),
                                fit: BoxFit.fill,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                          Positioned.fromRect(
                            rect: sceneRect,
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _ShelfDressingPainter(
                                  scale: s,
                                  dressings: dressings,
                                  decorations: decorations,
                                ),
                              ),
                            ),
                          ),
                          // Lights are alive: drawn over the painted, toned
                          // ornaments, flickering.
                          for (final (area, kind) in decorations)
                            if (kind == ShelfDecoration.candle)
                              Positioned.fromRect(
                                rect: onScreen(
                                  Rect.fromCircle(
                                    center: _ShelfDressingPainter.wickOn(area),
                                    radius: 70,
                                  ),
                                ),
                                child: LiveLight(flame: true, seed: area.left),
                              ),
                          for (final dressing in dressings)
                            for (var i = 0; i < dressing.bookends.length; i++)
                              if (bookendLightIn(
                                dressing.bookends[i],
                                dressing.style,
                                booksOnRight:
                                    dressing.bookends.length == 2 && i == 0,
                              )
                                  case final light?)
                                Positioned.fromRect(
                                  rect: onScreen(light),
                                  child: LiveLight(seed: light.left / 97),
                                ),
                          Positioned.fromRect(
                            rect: onScreen(ReceptionScene.character),
                            child: GestureDetector(
                              key: const ValueKey('curator-activate-button'),
                              behavior: HitTestBehavior.translucent,
                              onTap: widget.onTapCharacter,
                            ),
                          ),
                          for (final slot in slots) ...[
                            Positioned.fromRect(
                              rect: onScreen(slot.area),
                              child: GestureDetector(
                                key: ValueKey(
                                  slot.isOverflow
                                      ? 'scene-shelf-more'
                                      : 'scene-shelf-${slot.groups.single.shelf.id}',
                                ),
                                behavior: HitTestBehavior.opaque,
                                onTap: () =>
                                    _openShelf(slot, sceneRect, onScreen),
                                onLongPress: slot.isOverflow ||
                                        widget.onRenameShelf == null
                                    ? null
                                    : () => widget.onRenameShelf!(
                                        slot.groups.single.shelf),
                              ),
                            ),
                            _plate(
                              label: slot.label,
                              board: onScreen(slot.area),
                              fontSize: plateSize,
                            ),
                          ],
                          if (pile.isNotEmpty) ...[
                            // Pile at rest, under the spread layer.
                            if (!_spreadOpen)
                              for (var i = 0; i < pile.length; i++)
                                Positioned.fromRect(
                                  rect: pile[i],
                                  child: IgnorePointer(
                                    child: _LyingBook(
                                        item: reading[i], ribbonSlot: i),
                                  ),
                                ),
                            Positioned.fromRect(
                              rect: pile
                                  .reduce((a, b) => a.expandToInclude(b))
                                  .inflate(6),
                              child: GestureDetector(
                                key: const ValueKey('scene-desk-pile'),
                                behavior: HitTestBehavior.opaque,
                                onTap: _openSpread,
                              ),
                            ),
                          ],
                          if (widget.state == ReceptionSceneState.welcome &&
                              widget.onImport != null)
                            Positioned(
                              left: sceneRect.left +
                                  ReceptionScene.importAnchor.dx * s -
                                  80,
                              top: sceneRect.top +
                                  ReceptionScene.importAnchor.dy * s -
                                  20,
                              width: 160,
                              height: 40,
                              child: Center(
                                child: FilledButton.icon(
                                  key: const ValueKey('scene-import-button'),
                                  style: FilledButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12),
                                  ),
                                  onPressed: widget.isImporting
                                      ? null
                                      : widget.onImport,
                                  icon: widget.isImporting
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.add, size: 18),
                                  label: const Text('Importar PDF'),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_spreadOpen)
                ..._spreadLayer(
                  reading,
                  [for (final r in pile) r.shift(Offset(-scrolled, 0))],
                  targets,
                ),
            ],
          );
        },
      ),
    );
  }

  /// First view of a scene wider than the screen: the hand holding
  /// "Importar" on the welcome, otherwise the character at the desk.
  void _place(Rect scene, double s, double screenWidth) {
    if (_placed || !_scroll.hasClients) return;
    _placed = true;
    final focus = widget.state == ReceptionSceneState.welcome
        ? ReceptionScene.importAnchor.dx * s - screenWidth * 0.3
        : ReceptionScene.character.center.dx * s - screenWidth / 2;
    _scroll.jumpTo(
      (scene.left + focus).clamp(0.0, _scroll.position.maxScrollExtent),
    );
  }

  void _openShelf(
    SceneShelfSlot slot,
    Rect sceneRect,
    Rect Function(Rect) onScreen,
  ) {
    final box = _contentKey.currentContext!.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero);
    widget.onOpenShelf(
      slot,
      sceneRect.shift(origin),
      onScreen(slot.area).shift(origin),
    );
  }

  /// A small brass plate fixed to the front of the board under [board].
  Widget _plate({
    required String label,
    required Rect board,
    required double fontSize,
  }) {
    return Positioned(
      left: board.left,
      width: board.width,
      top: board.bottom + 1,
      child: IgnorePointer(
        child: Center(
          child: _NamePlate(label: label, fontSize: fontSize),
        ),
      ),
    );
  }

  /// Where the covers land: one or two rows on the front of the desk, before
  /// the character, larger than the scene as they come towards the reader.
  List<Rect> _spreadTargets(int count, Size screen, Rect scene, double s) {
    if (count == 0) return const [];
    final columns = math.min(count, screen.width >= 600 ? 6 : 3);
    final rows = (count / columns).ceil();
    const gap = 12.0;
    const labelSpace = 22.0;
    final coverW = math.min(
      (screen.width - 32 - (columns - 1) * gap) / columns,
      130.0,
    );
    final coverH = coverW / 0.68;
    final blockH = rows * (coverH + labelSpace) + (rows - 1) * gap;
    final half = (columns * coverW + (columns - 1) * gap) / 2;
    final wanted = scene.left + ReceptionScene.character.center.dx * s;
    final centerX = 16 + half > screen.width - 16 - half
        ? screen.width / 2
        : wanted.clamp(16 + half, screen.width - 16 - half).toDouble();
    final top = (scene.top + 1000 * s - blockH * 0.35)
        .clamp(16.0, math.max(16.0, screen.height - blockH - 16))
        .toDouble();
    return [
      for (var i = 0; i < count; i++)
        () {
          final row = i ~/ columns;
          final inRow = math.min(columns, count - row * columns);
          final col = i % columns;
          final rowWidth = inRow * coverW + (inRow - 1) * gap;
          return Rect.fromLTWH(
            centerX - rowWidth / 2 + col * (coverW + gap),
            top + row * (coverH + labelSpace + gap),
            coverW,
            coverH,
          );
        }(),
    ];
  }

  List<Widget> _spreadLayer(
    List<BookWithProgress> books,
    List<Rect> pile,
    List<Rect> targets,
  ) {
    return [
      Positioned.fill(
        child: GestureDetector(
          key: const ValueKey('desk-spread-scrim'),
          behavior: HitTestBehavior.opaque,
          onTap: _closeSpread,
          onHorizontalDragEnd: (_) => _closeSpread(),
          child: AnimatedBuilder(
            animation: _spread,
            builder: (context, _) => ColoredBox(
              color: Colors.black.withValues(alpha: 0.4 * _spread.value),
            ),
          ),
        ),
      ),
      for (var i = 0; i < books.length; i++)
        AnimatedBuilder(
          animation: _spread,
          builder: (context, _) {
            final start = i * 0.06;
            // Linear here: the book shapes each phase of its own motion.
            final t =
                ((_spread.value - start) / (1 - start * 2)).clamp(0.0, 1.0);
            return _SpreadBook(
              item: books[i],
              from: pile[i],
              to: targets[i],
              t: t,
              onTap: () => _openBook(books[i]),
              onLongPress: widget.onBookActions == null
                  ? null
                  : () => widget.onBookActions!(books[i]),
            );
          },
        ),
    ];
  }
}

/// One book travelling from the pile to the desk front. It turns about its
/// horizontal axis: the spine tips away, then the cover comes up facing the
/// reader. Every book turns the same way, there and back.
class _SpreadBook extends StatelessWidget {
  const _SpreadBook({
    required this.item,
    required this.from,
    required this.to,
    required this.t,
    required this.onTap,
    this.onLongPress,
  });

  final BookWithProgress item;
  final Rect from;
  final Rect to;
  final double t;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// Fraction of the motion spent sliding over to its place, lying down.
  static const double _slide = 0.5;

  @override
  Widget build(BuildContext context) {
    // 1. Slides off the pile to its place on the desk, still lying, while
    //    turning so its cover faces up (seen at a grazing angle).
    // 2. Stands up on its bottom edge, cover to the reader, slowing gently
    //    to rest: one continuous turn, no swap of shapes.
    final move = Curves.easeInOutCubic.transform((t / _slide).clamp(0.0, 1.0));
    final rise = Curves.easeInOutSine
        .transform(((t - _slide * 0.7) / (1 - _slide * 0.7)).clamp(0.0, 1.0));
    // Where it lies: the cover, flat on the desk, at the place it stands.
    final lyingAtPlace = Rect.fromLTWH(
      to.left,
      to.bottom - from.height,
      to.width,
      from.height,
    );
    final lyingRect = Rect.lerp(from, lyingAtPlace, move)!;
    // The lying book fades into its own cover seen from above.
    final coverShown = ((rise - 0.02) / 0.12).clamp(0.0, 1.0);
    final angle = -(math.pi / 2) * 0.94 * (1 - rise);
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: BookCoverArt(
        item: item,
        cacheWidthPx:
            (to.width * MediaQuery.devicePixelRatioOf(context)).round(),
      ),
    );
    final bounds = lyingRect.expandToInclude(to);
    Rect local(Rect r) => r.shift(-bounds.topLeft);
    return Positioned.fromRect(
      rect: bounds,
      child: GestureDetector(
        key: ValueKey('desk-book-${item.book.id}'),
        behavior: HitTestBehavior.translucent,
        onTap: t > 0.95 ? onTap : null,
        onLongPress: t > 0.95 ? onLongPress : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (coverShown < 1)
              Positioned.fromRect(
                rect: local(lyingRect),
                child: Opacity(
                  opacity: 1 - coverShown,
                  child: _LyingBook(item: item),
                ),
              ),
            if (coverShown > 0)
              Positioned.fromRect(
                rect: local(to),
                child: Opacity(
                  opacity: coverShown,
                  child: Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0018)
                      ..rotateX(angle),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4 * rise),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: cover,
                    ),
                  ),
                ),
              ),
            if (t > 0.9)
              Positioned(
                left: local(to).left,
                width: to.width,
                top: local(to).bottom + 4,
                child: Opacity(
                  opacity: ((t - 0.9) * 10).clamp(0.0, 1.0),
                  child: Text(
                    'p. ${item.progress?.currentPage ?? 1}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A book lying flat, seen from the front and a little above: the spine in
/// front, the cover on top and the page block at the left end.
class _LyingBook extends StatelessWidget {
  const _LyingBook({required this.item, this.ribbonSlot});

  final BookWithProgress item;

  /// Where along the page edge this book's ribbon comes out, so ribbons of
  /// a pile never hang over one another. Null hides the ribbon.
  final int? ribbonSlot;

  @override
  Widget build(BuildContext context) {
    final pages = item.book.pageCount;
    final current = item.progress?.currentPage ?? 0;
    return CustomPaint(
      painter: _LyingBookPainter(
        BookshelfMetrics.parseHexColor(item.book.spineColorHex),
        title: item.book.title,
        progress: pages > 0 ? (current / pages).clamp(0.0, 1.0) : 0,
        ribbonSlot: ribbonSlot,
      ),
    );
  }
}

class _LyingBookPainter extends CustomPainter {
  _LyingBookPainter(
    this.color, {
    required this.title,
    required this.progress,
    this.ribbonSlot,
  });

  final Color color;
  final String title;

  /// Fraction read: how deep in the page block the ribbon sits.
  final double progress;
  final int? ribbonSlot;

  @override
  void paint(Canvas canvas, Size size) {
    // The box holds three faces: the cover on top and the page block at the
    // left end, both seen behind the spine on the front.
    const depth = ReceptionScene.lyingDepth;
    const front = ReceptionScene.lyingBook;
    final dx = size.width * depth.dx / (front.width + depth.dx);
    final dy = size.height * depth.dy / (front.height + depth.dy);
    final w = size.width;
    final h = size.height;
    final stroke = math.max(0.7, h * 0.03);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF2B1D12);

    final top = Path()
      ..moveTo(0, 0)
      ..lineTo(w - dx, 0)
      ..lineTo(w, dy)
      ..lineTo(dx, dy)
      ..close();
    final end = Path()
      ..moveTo(0, 0)
      ..lineTo(dx, dy)
      ..lineTo(dx, h)
      ..lineTo(0, h - dy)
      ..close();
    final spine = RRect.fromRectAndCorners(
      Rect.fromLTRB(dx, dy, w, h),
      topRight: Radius.circular(h * 0.08),
      bottomRight: Radius.circular(h * 0.08),
    );

    // Cover on top, lit from above.
    canvas.drawPath(
      top,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(w / 2, 0),
          Offset(w / 2, dy),
          [
            Color.lerp(color, Colors.white, 0.22)!,
            Color.lerp(color, Colors.white, 0.06)!,
          ],
        ),
    );
    // Page block at the left end, between the two boards.
    canvas.drawPath(
        end, Paint()..color = Color.lerp(color, Colors.black, 0.2)!);
    final board = (h - dy) * 0.11;
    final pages = Path()
      ..moveTo(dx * 0.1, board)
      ..lineTo(dx, dy + board)
      ..lineTo(dx, h - board)
      ..lineTo(dx * 0.1, h - dy - board)
      ..close();
    canvas.drawPath(pages, Paint()..color = const Color(0xFFEFE3C6));
    final lines = Paint()
      ..color = const Color(0x66806A48)
      ..strokeWidth = math.max(0.4, h * 0.012);
    for (var k = 1; k < 6; k++) {
      final f = k / 6;
      final y0 = board + (h - dy - 2 * board) * f;
      canvas.drawLine(Offset(dx * 0.1, y0), Offset(dx, y0 + dy), lines);
    }
    // Rounded spine on the front.
    canvas.drawRRect(
      spine,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, dy),
          Offset(0, h),
          [
            Color.lerp(color, Colors.black, 0.18)!,
            Color.lerp(color, Colors.white, 0.14)!,
            color,
            Color.lerp(color, Colors.black, 0.35)!,
          ],
          const [0, 0.3, 0.6, 1],
        ),
    );
    final gold = Paint()
      ..color = const Color(0xD9D9B36A)
      ..strokeWidth = math.max(0.8, w * 0.01);
    final spineLength = w - dx;
    for (final f in const [0.1, 0.16, 0.84, 0.9]) {
      final x = dx + spineLength * f;
      canvas.drawLine(Offset(x, dy + 2), Offset(x, h - 2), gold);
    }

    canvas.drawPath(top, outline);
    canvas.drawPath(end, outline);
    canvas.drawRRect(spine, outline);
    // Title along the spine, between the inner bands.
    _paintTitle(
      canvas,
      title,
      center: Offset(dx + spineLength / 2, dy + (h - dy) / 2),
      maxLength: spineLength * 0.6,
      fontSize: (h - dy) * 0.36,
      color: BookshelfMetrics.contrastingInkFor(color),
      vertical: false,
    );
    if (ribbonSlot != null) _ribbon(canvas, size, dx, dy, board);
  }

  /// The red "stopped here" ribbon: it comes out between the pages at the
  /// depth read, slips over the edge of the page block and falls down the
  /// end of the book under its own weight.
  void _ribbon(Canvas canvas, Size size, double dx, double dy, double board) {
    final h = size.height;
    final width = math.max(2.5, (h - dy) * 0.2);
    // Staggered along the end so the ribbons of a pile never overlap.
    // Near the front corner of the page block, the side facing the reader.
    final along = 0.92 - 0.1 * (ribbonSlot! % 3);
    final blockTop = board + dy * along;
    final blockHeight = h - dy - 2 * board;
    final start = Offset(
      dx * along,
      blockTop + blockHeight * (0.08 + 0.84 * progress),
    );
    final fall = (h - dy) * 1.1;
    // Out of the pages, over the edge, then straight down with a slight
    // sway: a cubic centre line, thickened along its normal.
    // Out of the pages level with them, a short rounded bend, then a hang
    // straight down that only drifts outward (never back under the book).
    final c1 = start.translate(-width * 0.9, 0);
    final c2 = start.translate(-width * 1.1, fall * 0.25);
    final end = start.translate(-width * 1.0, fall);
    Offset at(double t) {
      final u = 1 - t;
      return start * (u * u * u) +
          c1 * (3 * u * u * t) +
          c2 * (3 * u * t * t) +
          end * (t * t * t);
    }

    const samples = 16;
    final left = <Offset>[];
    final right = <Offset>[];
    for (var k = 0; k <= samples; k++) {
      final t = k / samples;
      final a = at(math.max(0, t - 0.01));
      final b = at(math.min(1, t + 0.01));
      final dir = b - a;
      final len = dir.distance == 0 ? 1.0 : dir.distance;
      final normal = Offset(-dir.dy / len, dir.dx / len) * (width / 2);
      final p = at(t);
      left.add(p + normal);
      right.add(p - normal);
    }
    final tip = at(1) - (at(1) - at(0.95)) * 0.9;
    final path = Path()..moveTo(left.first.dx, left.first.dy);
    for (final p in left.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    path.lineTo(tip.dx, tip.dy); // the V notch at the tail
    for (final p in right.reversed) {
      path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path.shift(const Offset(1, 1.5)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          start,
          end,
          const [Color(0xFFC9342A), Color(0xFFA8241C), Color(0xFF861A13)],
          const [0, 0.5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _LyingBookPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.title != title ||
      oldDelegate.progress != progress ||
      oldDelegate.ribbonSlot != ribbonSlot;
}

class _NamePlate extends StatelessWidget {
  const _NamePlate({required this.label, required this.fontSize});

  final String label;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: fontSize * 0.6,
        vertical: fontSize * 0.12,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(1.5),
        border: Border.all(color: const Color(0xFF5E4520), width: 0.8),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE6C987), Color(0xFFB8914A), Color(0xFF8F6B2E)],
        ),
        boxShadow: const [
          BoxShadow(
              color: Color(0x66000000), blurRadius: 2, offset: Offset(0, 1)),
        ],
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: const Color(0xFF3A2810),
          fontSize: fontSize,
          height: 1.1,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Paints, in art pixels, the user's spines and bookends on the shelves and
/// an ornament on each unused compartment.
class _ShelfDressingPainter extends CustomPainter {
  _ShelfDressingPainter({
    required this.scale,
    required this.dressings,
    required this.decorations,
  });

  final double scale;
  final List<ShelfDressing> dressings;
  final List<(Rect, ShelfDecoration)> decorations;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(scale);
    for (final dressing in dressings) {
      for (final spine in dressing.spines) {
        _spine(
          canvas,
          spine.rect,
          BookshelfMetrics.parseHexColor(spine.item.book.spineColorHex),
          spine.item.book.title,
        );
      }
    }
    // Bookends and ornaments take the tone of the painted wood.
    canvas.saveLayer(
      Offset.zero & ReceptionScene.artSize,
      Paint()..colorFilter = sceneTone,
    );
    for (final dressing in dressings) {
      final ends = dressing.bookends;
      for (var i = 0; i < ends.length; i++) {
        paintBookend(
          canvas,
          ends[i],
          dressing.style,
          booksOnRight: ends.length == 2 && i == 0,
        );
      }
    }
    for (final (area, kind) in decorations) {
      final base = Offset(area.center.dx, area.bottom);
      switch (kind) {
        case ShelfDecoration.plant:
          _plant(canvas, base);
        case ShelfDecoration.vase:
          _vase(canvas, base);
        case ShelfDecoration.candle:
          _candle(canvas, base);
      }
    }
    canvas.restore();
    canvas.restore();
  }

  void _spine(Canvas canvas, Rect r, Color color, String title) {
    final ink = BookshelfMetrics.contrastingInkFor(color);
    final shape = RRect.fromRectAndCorners(
      r,
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = ui.Gradient.linear(
          r.centerLeft,
          r.centerRight,
          [
            Color.lerp(color, Colors.white, 0.16)!,
            color,
            Color.lerp(color, Colors.black, 0.32)!,
          ],
          const [0, 0.4, 1],
        ),
    );
    final band = Paint()
      ..color = ink.withValues(alpha: 0.4)
      ..strokeWidth = 3;
    for (final f in const [0.12, 0.88]) {
      final y = r.top + r.height * f;
      canvas.drawLine(Offset(r.left + 2, y), Offset(r.right - 2, y), band);
    }
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0x66000000),
    );
    // Title up the spine, between the bands.
    _paintTitle(
      canvas,
      title,
      center: r.center,
      maxLength: r.height * 0.7,
      fontSize: (r.width * 0.5).clamp(8.0, 16.0),
      color: ink,
      vertical: true,
    );
  }

  /// Ornaments stand on the board a little back from its front edge, seen
  /// from slightly above: tops and rims are ellipses, a contact shadow
  /// ties them to the wood.
  static const double _setBack = 6;

  /// Where the candle's wick ends, in art pixels.
  static Offset wickOn(Rect area) =>
      Offset(area.center.dx, area.bottom - _setBack - 101);

  /// Soft contact shadow, longer towards the back of the board.
  void _contact(Canvas canvas, Offset base, double width) {
    canvas.drawOval(
      Rect.fromCenter(
        center: base.translate(4, -1),
        width: width * 1.25,
        height: width * 0.22,
      ),
      Paint()
        ..color = const Color(0x77000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 0.08),
    );
  }

  /// A turned solid from its outline: [profile] gives the radius at each
  /// height (0 at the base, 1 at the top), shaded round with an elliptic
  /// rim at the top.
  void _turned(
    Canvas canvas,
    Offset base,
    double height,
    double Function(double y) profile,
    List<Color> shades, {
    bool showTop = true,
    Color? topColor,
  }) {
    const rimRatio = 0.28; // how much of the top we see from above
    const steps = 24;
    final left = <Offset>[];
    final right = <Offset>[];
    var widest = 0.0;
    for (var k = 0; k <= steps; k++) {
      final y = k / steps;
      final r = profile(y);
      widest = math.max(widest, r);
      left.add(Offset(base.dx - r, base.dy - y * height));
      right.add(Offset(base.dx + r, base.dy - y * height));
    }
    final rBase = profile(0);
    final rTop = profile(1);
    final body = Path()..moveTo(right.first.dx, right.first.dy);
    // Front of the base: the near half of its ellipse.
    body.arcTo(
      Rect.fromCenter(
          center: base, width: rBase * 2, height: rBase * 2 * rimRatio),
      0,
      math.pi,
      false,
    );
    for (final p in left.skip(1)) {
      body.lineTo(p.dx, p.dy);
    }
    for (final p in right.reversed) {
      body.lineTo(p.dx, p.dy);
    }
    body.close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(base.dx - widest, 0),
          Offset(base.dx + widest, 0),
          shades,
          const [0, 0.3, 0.65, 1],
        ),
    );
    if (!showTop || rTop <= 0) return;
    final top = Offset(base.dx, base.dy - height);
    canvas.drawOval(
      Rect.fromCenter(
          center: top, width: rTop * 2, height: rTop * 2 * rimRatio),
      Paint()..color = topColor ?? Color.lerp(shades[1], Colors.black, 0.35)!,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: top, width: rTop * 2, height: rTop * 2 * rimRatio),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Color.lerp(shades[1], Colors.white, 0.3)!,
    );
  }

  void _plant(Canvas canvas, Offset board) {
    final base = board.translate(0, -_setBack);
    _contact(canvas, base, 64);
    // Leaves behind the rim first, then the pot, then the front leaves.
    const leaves = [
      (-1.15, 66.0, Color(0xFF4A6E36), true),
      (-0.55, 92.0, Color(0xFF5A8442), true),
      (0.05, 104.0, Color(0xFF4A6E36), true),
      (0.6, 88.0, Color(0xFF638D48), true),
      (1.2, 62.0, Color(0xFF4A6E36), true),
      (-0.85, 58.0, Color(0xFF6E9A50), false),
      (0.85, 56.0, Color(0xFF5A8442), false),
    ];
    void leaf(double angle, double length, Color color) {
      canvas.save();
      canvas.translate(base.dx, base.dy - 50);
      canvas.rotate(angle);
      final blade = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-11, -length * 0.5, 0, -length)
        ..quadraticBezierTo(11, -length * 0.5, 0, 0);
      canvas.drawPath(
        blade,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(-8, 0),
            const Offset(8, 0),
            [
              Color.lerp(color, Colors.white, 0.15)!,
              color,
              Color.lerp(color, Colors.black, 0.3)!
            ],
            const [0, 0.5, 1],
          ),
      );
      canvas.drawLine(
        Offset.zero,
        Offset(0, -length * 0.92),
        Paint()
          ..color = Color.lerp(color, Colors.black, 0.35)!
          ..strokeWidth = 1.2,
      );
      canvas.restore();
    }

    for (final (a, l, c, back) in leaves) {
      if (back) leaf(a, l, c);
    }
    _turned(
      canvas,
      base,
      50,
      (y) => 24 + 8 * y + (y > 0.82 ? 5 : 0),
      const [
        Color(0xFFC98A5E),
        Color(0xFFB0693F),
        Color(0xFF8E4E2C),
        Color(0xFF5E321C),
      ],
      topColor: const Color(0xFF3A2618), // soil
    );
    for (final (a, l, c, back) in leaves) {
      if (!back) leaf(a, l * 0.9, c);
    }
  }

  void _vase(Canvas canvas, Offset board) {
    final base = board.translate(0, -_setBack);
    _contact(canvas, base, 52);
    // Dried stems rising out of the neck.
    final stem = Paint()
      ..color = const Color(0xFF7A6A3A)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    const tops = [Offset(-30, -158), Offset(4, -172), Offset(30, -146)];
    final neck = base.translate(0, -94);
    for (final top in tops) {
      final end = base + top;
      canvas.drawPath(
        Path()
          ..moveTo(neck.dx, neck.dy)
          ..quadraticBezierTo(
              neck.dx + top.dx * 0.2, end.dy + 30, end.dx, end.dy),
        stem,
      );
      canvas.drawCircle(
        end,
        6.5,
        Paint()
          ..shader = ui.Gradient.radial(
            end.translate(-2, -2),
            7,
            const [Color(0xFFE8BE62), Color(0xFFA9772C)],
          ),
      );
    }
    _turned(
      canvas,
      base,
      98,
      (y) {
        // Round belly narrowing to a neck with a lip.
        if (y > 0.9) return 12;
        if (y > 0.78) return 9;
        return 13 + 21 * math.sin(math.pi * (y / 0.78) * 0.95 + 0.12);
      },
      const [
        Color(0xFF8FB3BC),
        Color(0xFF5B8591),
        Color(0xFF3D6470),
        Color(0xFF233C44),
      ],
    );
    // Glaze highlight.
    canvas.drawOval(
      Rect.fromCenter(center: base.translate(-12, -42), width: 7, height: 34),
      Paint()
        ..color = const Color(0x55FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
  }

  void _candle(Canvas canvas, Offset board) {
    final base = board.translate(0, -_setBack);
    _contact(canvas, base, 54);
    const brass = [
      Color(0xFFF0D594),
      Color(0xFFD1A85A),
      Color(0xFF9C7634),
      Color(0xFF5E4519),
    ];
    // Saucer, stem and drip cup of the holder, then the candle.
    _turned(canvas, base, 7, (y) => 27 - 3 * y, brass);
    _turned(canvas, base.translate(0, -7), 30, (y) => 5 + 2 * y, brass,
        showTop: false);
    _turned(canvas, base.translate(0, -37), 6, (y) => 8 + 9 * y, brass);
    _turned(
      canvas,
      base.translate(0, -41),
      60,
      (y) => 8,
      const [
        Color(0xFFFFFBF0),
        Color(0xFFF2EAD8),
        Color(0xFFD9CDB3),
        Color(0xFFB0A285),
      ],
      topColor: const Color(0xFFE9DFC8),
    );
    // A drop of wax run down the side.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(base.dx - 5, base.dy - 101, 4, 18),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFFFFBF0),
    );
  }

  @override
  bool shouldRepaint(covariant _ShelfDressingPainter oldDelegate) =>
      oldDelegate.scale != scale ||
      oldDelegate.dressings != dressings ||
      oldDelegate.decorations != decorations;
}

/// Writes [title] centred on [center], on one line no longer than
/// [maxLength]; [vertical] runs it up a standing spine.
void _paintTitle(
  Canvas canvas,
  String title, {
  required Offset center,
  required double maxLength,
  required double fontSize,
  required Color color,
  required bool vertical,
}) {
  if (maxLength < fontSize * 2) return;
  final painter = TextPainter(
    text: TextSpan(
      text: title,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        height: 1,
      ),
    ),
    maxLines: 1,
    ellipsis: '…',
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxLength);
  canvas.save();
  canvas.translate(center.dx, center.dy);
  if (vertical) canvas.rotate(-math.pi / 2);
  painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  canvas.restore();
  painter.dispose();
}

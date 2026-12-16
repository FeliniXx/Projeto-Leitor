import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../curator_search/domain/curator_avatar_config.dart';
import '../../domain/reception_scene.dart';

/// The painted reception that opens the library: the character at the desk,
/// bookcases around, and the user's shelves tagged on them.
///
/// The scene fills the height of the screen; when it is wider than the screen
/// it can be dragged sideways.
class ReceptionSceneView extends StatefulWidget {
  const ReceptionSceneView({
    super.key,
    required this.state,
    required this.character,
    required this.slots,
    required this.readingCount,
    required this.onOpenShelf,
    required this.onOpenDesk,
    this.onImport,
    this.isImporting = false,
    this.onTapCharacter,
    this.onRenameShelf,
    this.playIntro = true,
  });

  final ReceptionSceneState state;
  final CuratorCharacter character;
  final List<SceneShelfSlot> slots;
  final int readingCount;

  /// Called with where the artwork is on screen and the compartment tapped.
  final void Function(SceneShelfSlot slot, Rect artRect, Rect focus)
      onOpenShelf;
  final void Function(Rect artRect, Rect focus) onOpenDesk;
  final VoidCallback? onImport;
  final bool isImporting;
  final VoidCallback? onTapCharacter;
  final ValueChanged<Shelf>? onRenameShelf;

  /// Whether the scene is on screen, so the welcome glide can run.
  final bool playIntro;

  @override
  State<ReceptionSceneView> createState() => _ReceptionSceneViewState();
}

class _ReceptionSceneViewState extends State<ReceptionSceneView> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _sceneKey = GlobalKey();
  Timer? _glideTimer;
  double _scale = 1;
  bool _placed = false;
  bool _glided = false;

  @override
  void didUpdateWidget(covariant ReceptionSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playIntro && !oldWidget.playIntro) _maybeGlide();
  }

  @override
  void dispose() {
    _glideTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _place() {
    if (_placed || !_scroll.hasClients) return;
    _placed = true;
    final welcome = widget.state == ReceptionSceneState.welcome;
    _jumpToArtLeft(
      welcome && widget.playIntro && !_glided
          ? ReceptionScene.welcomeFirstLeft
          : ReceptionScene.initialLeft(widget.state),
    );
    _maybeGlide();
  }

  /// On the welcome, the view moves from the character's face to her hand.
  void _maybeGlide() {
    if (_glided ||
        !widget.playIntro ||
        widget.state != ReceptionSceneState.welcome ||
        !_scroll.hasClients) {
      return;
    }
    _glided = true;
    _glideTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted || !_scroll.hasClients) return;
      unawaited(
        _scroll.animateTo(
          _clampedOffset(ReceptionScene.initialLeft(widget.state)),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeInOutCubic,
        ),
      );
    });
  }

  double _clampedOffset(double artLeft) {
    final position = _scroll.position;
    return (artLeft * _scale).clamp(0.0, position.maxScrollExtent);
  }

  void _jumpToArtLeft(double artLeft) =>
      _scroll.jumpTo(_clampedOffset(artLeft));

  /// Global rectangles of the artwork and of [area] (art pixels) inside it.
  (Rect, Rect) _globalRects(Rect area, double top) {
    final box = _sceneKey.currentContext!.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset(0, top));
    final art = origin &
        Size(
          ReceptionScene.artSize.width * _scale,
          ReceptionScene.artSize.height * _scale,
        );
    final focus = Rect.fromLTWH(
      origin.dx + area.left * _scale,
      origin.dy + area.top * _scale,
      area.width * _scale,
      area.height * _scale,
    );
    return (art, focus);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const art = ReceptionScene.artSize;
        _scale = math.max(
          constraints.maxHeight / art.height,
          constraints.maxWidth / art.width,
        );
        final sceneWidth = art.width * _scale;
        final sceneHeight = art.height * _scale;
        final top = (constraints.maxHeight - sceneHeight) / 2;
        Rect onScreen(Rect r) => Rect.fromLTWH(
              r.left * _scale,
              top + r.top * _scale,
              r.width * _scale,
              r.height * _scale,
            );

        if (!_placed) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _place());
        }

        final welcome = widget.state == ReceptionSceneState.welcome;
        return ScrollConfiguration(
          // The scene is dragged like a picture, with any pointer.
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: PointerDeviceKind.values.toSet(),
            scrollbars: false,
          ),
          child: SingleChildScrollView(
            key: const ValueKey('reception-scene'),
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            child: SizedBox(
              key: _sceneKey,
              width: sceneWidth,
              height: constraints.maxHeight,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: top,
                    width: sceneWidth,
                    height: sceneHeight,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      child: Image.asset(
                        ReceptionScene.artAsset(widget.character, widget.state),
                        key: ValueKey(widget.state),
                        fit: BoxFit.fill,
                        width: sceneWidth,
                        height: sceneHeight,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: onScreen(ReceptionScene.character),
                    child: GestureDetector(
                      key: const ValueKey('curator-activate-button'),
                      behavior: HitTestBehavior.translucent,
                      onTap: widget.onTapCharacter,
                    ),
                  ),
                  for (final slot in widget.slots)
                    Positioned.fromRect(
                      rect: onScreen(slot.area),
                      child: _ShelfHotspot(
                        key: ValueKey(
                          slot.isOverflow
                              ? 'scene-shelf-more'
                              : 'scene-shelf-${slot.groups.single.shelf.id}',
                        ),
                        slot: slot,
                        onTap: () {
                          final (artRect, focus) = _globalRects(slot.area, top);
                          widget.onOpenShelf(slot, artRect, focus);
                        },
                        onLongPress: slot.isOverflow ||
                                widget.onRenameShelf == null
                            ? null
                            : () =>
                                widget.onRenameShelf!(slot.groups.single.shelf),
                      ),
                    ),
                  if (!welcome)
                    Positioned.fromRect(
                      rect: onScreen(ReceptionScene.deskPile),
                      child: _DeskPileHotspot(
                        count: widget.readingCount,
                        onTap: () {
                          final (artRect, focus) =
                              _globalRects(ReceptionScene.deskPile, top);
                          widget.onOpenDesk(artRect, focus);
                        },
                      ),
                    ),
                  if (welcome && widget.onImport != null)
                    Positioned(
                      left: ReceptionScene.importAnchor.dx * _scale - 90,
                      top: top + ReceptionScene.importAnchor.dy * _scale - 24,
                      width: 180,
                      height: 48,
                      child: Center(
                        child: FilledButton.icon(
                          key: const ValueKey('scene-import-button'),
                          onPressed:
                              widget.isImporting ? null : widget.onImport,
                          icon: widget.isImporting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.add),
                          label: const Text('Importar PDF'),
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

/// A tagged compartment: the whole compartment opens it; the tag sits on the
/// shelf board under it.
class _ShelfHotspot extends StatelessWidget {
  const _ShelfHotspot({
    super.key,
    required this.slot,
    required this.onTap,
    this.onLongPress,
  });

  final SceneShelfSlot slot;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Transform.translate(
          offset: const Offset(0, 12),
          child: _SceneTag(label: slot.label, count: slot.bookCount),
        ),
      ),
    );
  }
}

class _DeskPileHotspot extends StatelessWidget {
  const _DeskPileHotspot({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('scene-desk-pile'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Align(
        alignment: Alignment.topCenter,
        child: _SceneTag(label: 'Lendo', count: count),
      ),
    );
  }
}

class _SceneTag extends StatelessWidget {
  const _SceneTag({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xD92B1E14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '$count',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

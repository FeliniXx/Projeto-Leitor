import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/settings_providers.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/books_dao.dart';
import '../../domain/bookshelf_metrics.dart';
import '../../domain/reception_scene.dart';
import 'bookend_art.dart';
import 'revealing_book.dart';

/// One row of books in a [SceneZoomPage].
class SceneZoomSection {
  const SceneZoomSection({required this.books, this.title, this.shelf});

  final List<BookWithProgress> books;

  /// Shown above the row when the page holds several sections.
  final String? title;

  /// The shelf these books are on, if any, so its name can be edited.
  final Shelf? shelf;
}

/// Reads the rows of a [SceneZoomPage] from the library, so the page follows
/// changes made while it is open (a renamed shelf, a removed book).
typedef SceneZoomSections = List<SceneZoomSection> Function(WidgetRef ref);

/// Zooms the painted scene into [focus] and stands the books of [sections]
/// in front of it.
///
/// On a shelf the books show their spines; tapping one turns it to show its
/// cover, and tapping the cover opens it. Scrolling the row or leaving turns
/// them back. On the desk ([startRevealed]) the covers show from the start,
/// with the page where reading stopped.
Future<void> openSceneZoom(
  BuildContext context, {
  required String artAsset,
  required Rect artRect,
  required Rect focus,
  required String title,
  required SceneZoomSections sections,
  required ValueChanged<BookWithProgress> onOpenBook,
  ValueChanged<BookWithProgress>? onBookActions,
  ValueChanged<Shelf>? onRenameShelf,
  bool startRevealed = false,
}) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 560),
      reverseTransitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (context, animation, _) => SceneZoomPage(
        animation: animation,
        artAsset: artAsset,
        artRect: artRect,
        focus: focus,
        title: title,
        sections: sections,
        startRevealed: startRevealed,
        onOpenBook: onOpenBook,
        onBookActions: onBookActions,
        onRenameShelf: onRenameShelf,
      ),
    ),
  );
}

class SceneZoomPage extends ConsumerStatefulWidget {
  const SceneZoomPage({
    super.key,
    required this.animation,
    required this.artAsset,
    required this.artRect,
    required this.focus,
    required this.title,
    required this.sections,
    required this.startRevealed,
    required this.onOpenBook,
    this.onBookActions,
    this.onRenameShelf,
  });

  final Animation<double> animation;
  final String artAsset;

  /// Where the artwork was on screen, and the part of it to zoom into.
  final Rect artRect;
  final Rect focus;
  final String title;
  final SceneZoomSections sections;
  final bool startRevealed;
  final ValueChanged<BookWithProgress> onOpenBook;
  final ValueChanged<BookWithProgress>? onBookActions;
  final ValueChanged<Shelf>? onRenameShelf;

  @override
  ConsumerState<SceneZoomPage> createState() => _SceneZoomPageState();
}

class _SceneZoomPageState extends ConsumerState<SceneZoomPage> {
  String? _revealedId;

  void _tapBook(BookWithProgress item) {
    if (widget.startRevealed || _revealedId == item.book.id) {
      Navigator.of(context).pop();
      widget.onOpenBook(item);
      return;
    }
    setState(() => _revealedId = item.book.id);
  }

  bool _onScroll(ScrollStartNotification notification) {
    if (notification.dragDetails != null && _revealedId != null) {
      setState(() => _revealedId = null);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final content = CurvedAnimation(
      parent: widget.animation,
      curve: const Interval(0.5, 1, curve: Curves.easeOut),
    );
    final sections = widget.sections(ref);
    final shelf = sections.length == 1 ? sections.single.shelf : null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: widget.animation,
            builder: (context, _) {
              final v = Curves.easeInOutCubic.transform(widget.animation.value);
              return Stack(
                fit: StackFit.expand,
                children: [
                  _ZoomedArt(
                    asset: widget.artAsset,
                    artRect: widget.artRect,
                    focus: widget.focus,
                    screen: Offset.zero & size,
                    progress: v,
                  ),
                  ColoredBox(color: Colors.black.withValues(alpha: 0.4 * v)),
                ],
              );
            },
          ),
          FadeTransition(
            opacity: content,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const BackButton(color: Colors.white),
                      Expanded(
                        child: GestureDetector(
                          onTap: shelf == null || widget.onRenameShelf == null
                              ? null
                              : () => widget.onRenameShelf!(shelf),
                          child: Text(
                            shelf?.name ?? widget.title,
                            key: const ValueKey('scene-zoom-title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final count = sections.length;
                        if (count == 0) {
                          return const Center(
                            child: Text(
                              'Nenhum livro aqui.',
                              style: TextStyle(color: Colors.white70),
                            ),
                          );
                        }
                        // At most two shelves fit the screen; more scroll.
                        final perSection =
                            constraints.maxHeight / math.min(count, 2);
                        final hasTitles = count > 1;
                        final bookHeight = math
                            .min(
                              280.0,
                              perSection - (hasTitles ? 64 : 48),
                            )
                            .clamp(90.0, 280.0);
                        return ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context).copyWith(
                            dragDevices: PointerDeviceKind.values.toSet(),
                          ),
                          child: NotificationListener<ScrollStartNotification>(
                            onNotification: _onScroll,
                            child: ListView(
                              physics: count > 1
                                  ? null
                                  : const NeverScrollableScrollPhysics(),
                              children: [
                                for (final section in sections)
                                  _BookRow(
                                    section: section,
                                    showTitle: hasTitles,
                                    bookHeight: bookHeight,
                                    minHeight: perSection,
                                    isRevealed: (item) =>
                                        widget.startRevealed ||
                                        _revealedId == item.book.id,
                                    showProgress: widget.startRevealed,
                                    onTap: _tapBook,
                                    onLongPress: widget.onBookActions,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The artwork, moved and scaled so that [focus] grows from where it was on
/// screen to fill the screen as [progress] goes from 0 to 1.
class _ZoomedArt extends StatelessWidget {
  const _ZoomedArt({
    required this.asset,
    required this.artRect,
    required this.focus,
    required this.screen,
    required this.progress,
  });

  final String asset;
  final Rect artRect;
  final Rect focus;
  final Rect screen;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final fill = math.max(
      screen.width / focus.width,
      screen.height / focus.height,
    );
    final scale = 1 + (fill - 1) * progress;
    final center = Offset.lerp(focus.center, screen.center, progress)!;
    // Screen point p lands on scale·p + shift; the focus center on [center].
    final shift = center - focus.center * scale;
    final topLeft = artRect.topLeft;
    final local = topLeft * scale + shift - topLeft;
    return Stack(
      children: [
        Positioned.fromRect(
          rect: artRect,
          child: Transform(
            transform: Matrix4.translationValues(local.dx, local.dy, 0)
              ..scaleByDouble(scale, scale, 1, 1),
            child: Image.asset(asset, fit: BoxFit.fill, gaplessPlayback: true),
          ),
        ),
      ],
    );
  }
}

class _BookRow extends StatelessWidget {
  const _BookRow({
    required this.section,
    required this.showTitle,
    required this.bookHeight,
    required this.minHeight,
    required this.isRevealed,
    required this.showProgress,
    required this.onTap,
    this.onLongPress,
  });

  final SceneZoomSection section;
  final bool showTitle;
  final double bookHeight;
  final double minHeight;
  final bool Function(BookWithProgress) isRevealed;
  final bool showProgress;
  final ValueChanged<BookWithProgress> onTap;
  final ValueChanged<BookWithProgress>? onLongPress;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      color: Colors.white.withValues(alpha: 0.85),
      fontSize: 12,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showTitle && section.title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Text(
                section.title!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          SizedBox(
            height: bookHeight + (showProgress ? 24 : 0),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              // A bookend at each end of the row.
              itemCount: section.books.length + 2,
              separatorBuilder: (context, index) => const SizedBox(width: 6),
              itemBuilder: (context, slot) {
                if (slot == 0 || slot == section.books.length + 1) {
                  final endHeight = bookHeight * 0.8;
                  return Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      key: ValueKey(
                        slot == 0 ? 'zoom-bookend-left' : 'zoom-bookend-right',
                      ),
                      width: endHeight * 0.55,
                      height: endHeight,
                      child: Consumer(
                        builder: (context, ref, _) => BookendArt(
                          style: BookendStyle.resolve(
                            section.shelf?.id ?? section.title ?? '',
                            ref.watch(appSettingsProvider).shelfBookends,
                          ),
                          booksOnRight: slot == 0,
                        ),
                      ),
                    ),
                  );
                }
                final index = slot - 1;
                final item = section.books[index];
                // Books differ a little in height, like on a real shelf.
                final height = bookHeight *
                    BookshelfMetrics.spineHeightForBook(
                      index,
                      item.book.pageCount,
                    ) /
                    188;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showProgress)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'p. ${item.progress?.currentPage ?? 1}',
                          style: labelStyle,
                        ),
                      ),
                    RevealingBook(
                      item: item,
                      height: height,
                      revealed: isRevealed(item),
                      onTap: () => onTap(item),
                      onLongPress:
                          onLongPress == null ? null : () => onLongPress!(item),
                    ),
                  ],
                );
              },
            ),
          ),
          // The shelf board the books stand on, as thick as the painted
          // ones: a light top surface and the front edge below it.
          Container(
            height: bookHeight * 0.13 + 6,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFA9774A),
                  Color(0xFF8A5C35),
                  Color(0xFF6E4628),
                  Color(0xFF4E301B),
                ],
                stops: [0, 0.22, 0.24, 1],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

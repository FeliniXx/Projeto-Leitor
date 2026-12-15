import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/reading_themes.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../curator_search/domain/curator_avatar_config.dart';
import '../../curator_search/domain/wake_word_engine.dart';
import '../domain/bookshelf_metrics.dart';
import 'widgets/curator_desk_stage.dart';
import 'widgets/red_ribbon_bookmark.dart';

/// Foreground "Mesa de Leitura" showcasing:
/// 1. [CuratorDeskStage]: Librarian behind the desk presenting books with an
///    open upward palm + the user's loaded digital collection on background shelves.
/// 2. The physical walnut desk surface holding strictly `in_progress` books for
///    1-tap resume.
class ReadingDeskView extends StatelessWidget {
  const ReadingDeskView({
    super.key,
    required this.inProgressBooks,
    required this.onResumeBook,
    required this.onActivateCurator,
    this.onImportPdf,
    this.onBookActions,
    this.collectionBooks = const [],
    this.animatePresentation = true,
    this.avatarConfig = const CuratorAvatarConfig(),
    this.wakeWordEnabled = false,
    this.wakeWordState = WakeWordState.stopped,
  });

  final List<BookWithProgress> inProgressBooks;
  final List<BookWithProgress> collectionBooks;
  final bool animatePresentation;
  final ValueChanged<BookWithProgress> onResumeBook;
  final VoidCallback onActivateCurator;
  final VoidCallback? onImportPdf;
  final ValueChanged<BookWithProgress>? onBookActions;
  final CuratorAvatarConfig avatarConfig;
  final bool wakeWordEnabled;
  final WakeWordState wakeWordState;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('reading-desk-view'),
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDFCCA8), Color(0xFFC8A579)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF8C6642).withValues(alpha: 0.78),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CuratorDeskStage(
            collectionBooks: collectionBooks,
            inProgressBooks: inProgressBooks,
            avatarConfig: avatarConfig,
            wakeWordEnabled: wakeWordEnabled,
            wakeWordState: wakeWordState,
            triggerPresentation: animatePresentation,
            onActivateCurator: onActivateCurator,
          ),
          const SizedBox(height: 10),
          if (inProgressBooks.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppPalettes.warmWoodLight.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(12),
              ),
              child: collectionBooks.isEmpty
                  ? Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Nenhum livro iniciado ainda. Importe um PDF para começar sua leitura na mesa.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppPalettes.inkPrimary,
                            ),
                          ),
                        ),
                        if (onImportPdf != null) ...[
                          const SizedBox(width: 8),
                          FilledButton.tonalIcon(
                            key: const ValueKey('desk-import-pdf-button'),
                            onPressed: onImportPdf,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text(
                              'Importar PDF',
                              style: TextStyle(fontSize: 11.5),
                            ),
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  : const Text(
                      'Abra qualquer livro nas prateleiras ao fundo para trazê-lo para sua mesa.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppPalettes.inkPrimary,
                      ),
                    ),
            )
          else
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: inProgressBooks.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = inProgressBooks[index];
                  final onActions = onBookActions;
                  return _DeskBookCard(
                    item: item,
                    onTap: () => onResumeBook(item),
                    onActions: onActions == null ? null : () => onActions(item),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _DeskBookCard extends StatelessWidget {
  const _DeskBookCard({
    required this.item,
    required this.onTap,
    this.onActions,
  });

  final BookWithProgress item;
  final VoidCallback onTap;
  final VoidCallback? onActions;

  @override
  Widget build(BuildContext context) {
    final book = item.book;
    final page = item.progress?.currentPage ?? 1;
    final coverColor = BookshelfMetrics.parseHexColor(book.spineColorHex);
    final hasCover = book.coverImagePath != null &&
        book.coverImagePath!.isNotEmpty &&
        File(book.coverImagePath!).existsSync();

    return Material(
      color: AppPalettes.warmWoodLight,
      borderRadius: BorderRadius.circular(12),
      elevation: 2,
      child: InkWell(
        key: ValueKey('desk-book-${book.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 232,
          child: Row(
            children: [
              SizedBox(
                width: 86,
                height: 132,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(12),
                      ),
                      child: hasCover
                          ? ColoredBox(
                              color: Color.lerp(
                                    coverColor,
                                    Colors.black,
                                    0.28,
                                  ) ??
                                  coverColor,
                              child: Image.file(
                                File(book.coverImagePath!),
                                fit: BoxFit.contain,
                              ),
                            )
                          : Container(
                              color: coverColor,
                              padding: const EdgeInsets.all(6),
                              alignment: Alignment.center,
                              child: Text(
                                book.title,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: BookshelfMetrics.contrastingInkFor(
                                    coverColor,
                                  ),
                                ),
                              ),
                            ),
                    ),
                    const Positioned(
                      top: 0,
                      right: 6,
                      child: RedRibbonBookmark(isSpineView: false),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: AppPalettes.inkPrimary,
                        ),
                      ),
                      if (book.author != null &&
                          book.author!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          book.author!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color:
                                AppPalettes.inkPrimary.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                      const Spacer(),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: item.completionRatio,
                          minHeight: 5,
                          backgroundColor: AppPalettes.warmWoodSurface,
                          color: AppPalettes.ribbonRed,
                        ),
                      ),
                      if (onActions == null) const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Retomar p. $page',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppPalettes.ribbonRed,
                              ),
                            ),
                          ),
                          if (onActions != null)
                            IconButton(
                              key: ValueKey('desk-actions-${book.id}'),
                              tooltip: 'Opções do livro',
                              onPressed: onActions,
                              iconSize: 18,
                              color: AppPalettes.inkPrimary
                                  .withValues(alpha: 0.72),
                              style: IconButton.styleFrom(
                                minimumSize: const Size(36, 32),
                                padding: EdgeInsets.zero,
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.more_vert_rounded),
                            ),
                        ],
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

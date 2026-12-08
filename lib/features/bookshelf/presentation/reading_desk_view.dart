import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/reading_themes.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../curator_search/domain/curator_avatar_config.dart';
import '../../curator_search/domain/wake_word_engine.dart';
import '../../curator_search/presentation/widgets/curator_avatar_widget.dart';
import '../domain/bookshelf_metrics.dart';
import 'widgets/red_ribbon_bookmark.dart';

/// Foreground "Mesa de Leitura" showcasing exclusively books currently in
/// progress (`readingStatus == in_progress`) for 1-tap resume, alongside the
/// Curator dock ("Hey, Curador!" indicator + activation button).
class ReadingDeskView extends StatelessWidget {
  const ReadingDeskView({
    super.key,
    required this.inProgressBooks,
    required this.onResumeBook,
    required this.onActivateCurator,
    this.avatarConfig = const CuratorAvatarConfig(),
    this.wakeWordEnabled = false,
    this.wakeWordState = WakeWordState.stopped,
  });

  final List<BookWithProgress> inProgressBooks;
  final ValueChanged<BookWithProgress> onResumeBook;
  final VoidCallback onActivateCurator;
  final CuratorAvatarConfig avatarConfig;
  final bool wakeWordEnabled;
  final WakeWordState wakeWordState;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isListening =
        wakeWordEnabled && wakeWordState == WakeWordState.listening;

    return Container(
      key: const ValueKey('reading-desk-view'),
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDFCCA8), Color(0xFFCFB389)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF9C7B56).withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 88),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/flow/scenes/library_desk_scene.jpg',
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.30),
                      errorBuilder: (_, __, ___) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF5D3A22), Color(0xFF8C623E)],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            const Color(0xFF2B1B10).withValues(alpha: 0.78),
                            const Color(0xFF2B1B10).withValues(alpha: 0.35),
                            const Color(0xFF2B1B10).withValues(alpha: 0.65),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.menu_book_rounded,
                                    size: 18,
                                    color: Color(0xFFF6EFE2),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Mesa de Leitura',
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFFFBF5E6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                inProgressBooks.isEmpty
                                    ? 'Nenhum livro em andamento no momento'
                                    : '${inProgressBooks.length} '
                                        '${inProgressBooks.length == 1 ? 'leitura ativa' : 'leituras ativas'} '
                                        'para retomar em 1 toque',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFFEDE0CA),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFBF5E6)
                                      .withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF7A5636),
                                  ),
                                ),
                                child: const Text(
                                  'Bem-vindo! Pronto para ler?',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppPalettes.inkPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          key: const ValueKey('curator-activate-button'),
                          onTap: onActivateCurator,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppPalettes.warmWoodLight
                                  .withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(999),
                              border:
                                  Border.all(color: AppPalettes.shelfLedge),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CuratorAvatarWidget(
                                  config: avatarConfig,
                                  expression: isListening
                                      ? CuratorExpression.listening
                                      : CuratorExpression.idle,
                                  size: 32,
                                ),
                                const SizedBox(width: 6),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Curador',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppPalettes.inkPrimary,
                                      ),
                                    ),
                                    if (wakeWordEnabled)
                                      Text(
                                        isListening
                                            ? '"Hey, Curador!" ativo'
                                            : 'Voz aguardando',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isListening
                                              ? AppPalettes.ribbonRed
                                              : AppPalettes.inkPrimary
                                                  .withValues(alpha: 0.65),
                                        ),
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (inProgressBooks.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppPalettes.warmWoodLight.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Abra qualquer livro nas prateleiras ao fundo para trazê-lo para sua mesa.',
                style: TextStyle(fontSize: 12, color: AppPalettes.inkPrimary),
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
                  return _DeskBookCard(
                    item: item,
                    onTap: () => onResumeBook(item),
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
  });

  final BookWithProgress item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final book = item.book;
    final page = item.progress?.currentPage ?? 1;
    final pct = (item.completionRatio * 100).round();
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
          width: 215,
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 132,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(12),
                      ),
                      child: hasCover
                          ? Image.file(
                              File(book.coverImagePath!),
                              fit: BoxFit.cover,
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
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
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
                      const SizedBox(height: 5),
                      Text(
                        'Retomar p. $page ($pct%)',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppPalettes.ribbonRed,
                        ),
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

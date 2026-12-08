import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../app/theme/reading_themes.dart';
import 'book_reader_screen.dart';

/// Multi-document split-screen workspace allowing two independent PDFs (or two
/// chapters of the same book) to be read and annotated side by side with S Pen.
class SplitBookReaderScreen extends ConsumerWidget {
  const SplitBookReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(splitReaderSessionProvider);
    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Leitura em Tela Dividida')),
        body: const Center(
          child: Text('Nenhum documento selecionado para leitura.'),
        ),
      );
    }

    final primary = session.primaryBook;
    final secondary = session.secondaryBook;
    if (secondary == null) {
      return BookReaderScreen(
        key: ValueKey('single_${primary.book.id}'),
        item: primary,
        paneId: 'primary',
      );
    }

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;
          if (!isWide) {
            final showSecondary = session.activePaneId == 'secondary';
            return Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Voltar',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        Expanded(
                          child: SegmentedButton<String>(
                            segments: [
                              ButtonSegment<String>(
                                value: 'primary',
                                label: Text(
                                  primary.book.title,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ButtonSegment<String>(
                                value: 'secondary',
                                label: Text(
                                  secondary.book.title,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            selected: {session.activePaneId},
                            onSelectionChanged: (sel) => ref
                                .read(splitReaderSessionProvider.notifier)
                                .setActivePane(sel.first),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Alternar painéis',
                          onPressed: () => ref
                              .read(splitReaderSessionProvider.notifier)
                              .swapPanes(),
                          icon: const Icon(Icons.swap_horiz),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: showSecondary ? 1 : 0,
                    children: [
                      BookReaderScreen(
                        key: ValueKey('primary_${primary.book.id}'),
                        item: primary,
                        paneId: 'primary',
                        embedded: true,
                      ),
                      BookReaderScreen(
                        key: ValueKey('secondary_${secondary.book.id}'),
                        item: secondary,
                        paneId: 'secondary',
                        embedded: true,
                        onClosePane: () => ref
                            .read(splitReaderSessionProvider.notifier)
                            .closeSecondary(),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          final totalWidth = constraints.maxWidth - 10;
          final leftWidth = (totalWidth * session.splitRatio).clamp(
            260.0,
            totalWidth - 260.0,
          );
          final rightWidth = totalWidth - leftWidth;

          return Row(
            children: [
              SizedBox(
                width: leftWidth,
                child: BookReaderScreen(
                  key: ValueKey('primary_${primary.book.id}'),
                  item: primary,
                  paneId: 'primary',
                  embedded: true,
                  onClosePane: () => Navigator.of(context).pop(),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) {
                  if (totalWidth <= 0) return;
                  final deltaRatio = details.delta.dx / totalWidth;
                  ref
                      .read(splitReaderSessionProvider.notifier)
                      .setSplitRatio(session.splitRatio + deltaRatio);
                },
                child: Container(
                  width: 10,
                  color: AppPalettes.shelfLedge.withValues(alpha: 0.45),
                  child: Center(
                    child: Container(
                      width: 3,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white70,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: rightWidth,
                child: BookReaderScreen(
                  key: ValueKey('secondary_${secondary.book.id}'),
                  item: secondary,
                  paneId: 'secondary',
                  embedded: true,
                  onClosePane: () => ref
                      .read(splitReaderSessionProvider.notifier)
                      .closeSecondary(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../curator_search/domain/curator_avatar_config.dart';
import '../../curator_search/domain/wake_word_engine.dart';
import '../../curator_search/presentation/curator_assistant_sheet.dart';
import '../../settings/presentation/settings_screen.dart';
import '../domain/library_filter_state.dart';
import 'library_entrance_screen.dart';
import 'reading_desk_view.dart';
import 'widgets/book_actions_sheet.dart';
import 'widgets/book_block_card.dart';
import 'widgets/library_filter_sheet.dart';
import 'widgets/shelf_dialogs.dart';
import 'widgets/wood_shelf_surface.dart';

/// Spatial Home environment combining:
/// 1. Optional lightweight (<1.5s) door-opening entrance with instant tap skip.
/// 2. Foreground "Mesa de Leitura" showcasing strictly `in_progress` books.
/// 3. Filterable background bookshelves controlled via top-right Filter button or
///    Curator voice commands (`"Hey, Curador!"`).
///
/// Kept completely free of `pdfrx` imports so full widget/flow tests run in VM.
class LibraryHomeView extends ConsumerStatefulWidget {
  const LibraryHomeView({
    super.key,
    required this.onOpenBook,
    this.onOpenSemanticSearch,
    this.onOpenFocusMode,
    this.onOpenCloudSync,
    this.onOpenCuratorCustomization,
    this.onOpenSplitWorkspace,
    this.onOpenBookInSplit,
    this.onOffloadBook,
    this.onRunOcr,
    this.onImportPdf,
    this.onRegenerateCovers,
    this.onReanalyzeMetadata,
    this.isImporting = false,
  });

  final ValueChanged<BookWithProgress> onOpenBook;
  final ValueChanged<String?>? onOpenSemanticSearch;
  final VoidCallback? onOpenFocusMode;
  final VoidCallback? onOpenCloudSync;
  final VoidCallback? onOpenCuratorCustomization;
  final VoidCallback? onOpenSplitWorkspace;
  final ValueChanged<BookWithProgress>? onOpenBookInSplit;
  final Future<void> Function(BookWithProgress item)? onOffloadBook;
  final Future<void> Function(BookWithProgress item)? onRunOcr;
  final VoidCallback? onImportPdf;
  final Future<int> Function()? onRegenerateCovers;
  final Future<int> Function()? onReanalyzeMetadata;
  final bool isImporting;

  @override
  ConsumerState<LibraryHomeView> createState() => _LibraryHomeViewState();
}

class _LibraryHomeViewState extends ConsumerState<LibraryHomeView>
    with WidgetsBindingObserver {
  bool _entranceDismissed = false;
  StreamSubscription<WakeWordDetection>? _wakeSub;
  WakeWordEngine? _observedEngine;
  bool _assistantOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final engine = ref.read(wakeWordEngineProvider);
    if (!identical(_observedEngine, engine)) {
      _observedEngine = engine;
      unawaited(_wakeSub?.cancel());
      _wakeSub = engine.detections.listen(_handleWakeDetection);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final engine = _observedEngine;
    if (engine == null) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(engine.stopListening());
    } else if (state == AppLifecycleState.inactive &&
        engine.isMicrophoneActive) {
      unawaited(engine.stopListening());
    } else if (state == AppLifecycleState.resumed) {
      if (ref.read(appSettingsProvider).enableWakeWord) {
        unawaited(engine.startListening(requestPermission: false));
      }
      if (ref.read(activeCloudProviderTypeProvider) != null &&
          ref.read(appSettingsProvider).autoSyncEnabled) {
        unawaited(ref.read(syncEngineProvider).runAutoSync());
      }
      final autoShelf = ref.read(autoShelfServiceProvider);
      if (autoShelf.hasCloudLlm) {
        unawaited(
          autoShelf.processPendingEnrichmentQueueAsync(
            isOnline: ref.read(networkProbeProvider),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_wakeSub?.cancel());
    super.dispose();
  }

  void _handleWakeDetection(WakeWordDetection detection) {
    if (!mounted || _assistantOpen) return;
    _openCuratorAssistant(
      initialCommand: detection.trailingCommand.isEmpty
          ? null
          : detection.trailingCommand,
    );
  }

  void _openCuratorAssistant({String? initialCommand}) {
    if (!mounted) return;
    _assistantOpen = true;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => CuratorAssistantSheet(
          initialCommand: initialCommand,
          onOpenSemanticSearch: (query) =>
              widget.onOpenSemanticSearch?.call(query),
        ),
      ).whenComplete(() {
        _assistantOpen = false;
      }),
    );
  }

  void _openFilterSheet() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const LibraryFilterSheet(),
      ),
    );
  }

  void _openSettings() {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SettingsScreen(
            onOpenCloudSync: widget.onOpenCloudSync,
            onRegenerateCovers: widget.onRegenerateCovers,
            onReanalyzeMetadata: widget.onReanalyzeMetadata,
          ),
        ),
      ),
    );
  }

  Future<void> _renameShelf(Shelf shelf) async {
    final dao = ref.read(booksDaoProvider);
    final name = await showShelfNameDialog(
      context,
      title: 'Renomear prateleira',
      shelves: ref.read(shelvesProvider).asData?.value ?? const [],
      initialName: shelf.name,
    );
    if (name != null) await dao.renameShelf(shelf.id, name);
  }

  void _openBookActions(BookWithProgress item) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => BookActionsSheet(
          item: item,
          onOpenInSplitScreen: widget.onOpenBookInSplit,
          onOffloadBook: widget.onOffloadBook,
          onRunOcr: widget.onRunOcr,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final groupsAsync = ref.watch(bookshelfGroupsProvider);
    final inProgressAsync = ref.watch(inProgressBooksProvider);
    final filter = ref.watch(bookFilterProvider);
    final datePreset = ref.watch(dateFilterPresetProvider);
    final wakeStateAsync = ref.watch(wakeWordStateProvider);
    final profile = ref.watch(curatorProfileProvider).value;
    final avatarConfig = profile != null
        ? CuratorAvatarConfig.fromJsonString(profile.avatarConfigJson)
        : const CuratorAvatarConfig();

    final hasActiveFilter = LibraryFilterState(
      filter: filter,
      datePreset: datePreset,
    ).hasActiveFilter;

    final wakeState = wakeStateAsync.asData?.value ??
        ref.read(wakeWordEngineProvider).state;

    final showEntrance =
        settings.enableEntranceAnimation && !_entranceDismissed;

    final inProgressBooks =
        inProgressAsync.asData?.value ?? const <BookWithProgress>[];
    final seenBookIds = <String>{};
    final collectionBooks = <BookWithProgress>[];
    for (final item in inProgressBooks) {
      if (seenBookIds.add(item.book.id)) {
        collectionBooks.add(item);
      }
    }
    final loadedGroups = groupsAsync.asData?.value;
    if (loadedGroups != null) {
      for (final group in loadedGroups) {
        for (final item in group.books) {
          if (seenBookIds.add(item.book.id)) {
            collectionBooks.add(item);
          }
        }
      }
    }

    const actionConstraints = BoxConstraints(minWidth: 34, minHeight: 34);
    const actionPadding = EdgeInsets.symmetric(horizontal: 6);

    return ColoredBox(
      color: const Color(0xFF1A120B),
      child: Stack(
        children: [
          AnimatedOpacity(
            opacity: showEntrance ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeInOut,
            child: Scaffold(
            appBar: AppBar(
              title: const Text('Estante Inteligente'),
              actions: [
                IconButton(
                  key: const ValueKey('shelf-filter-button'),
                  tooltip: 'Filtrar prateleiras',
                  visualDensity: VisualDensity.compact,
                  padding: actionPadding,
                  constraints: actionConstraints,
                  icon: Badge(
                    isLabelVisible: hasActiveFilter,
                    child: const Icon(Icons.filter_list_rounded),
                  ),
                  onPressed: _openFilterSheet,
                ),
                IconButton(
                  tooltip: 'Busca Semântica & Curador',
                  visualDensity: VisualDensity.compact,
                  padding: actionPadding,
                  constraints: actionConstraints,
                  icon: const Icon(Icons.auto_awesome),
                  onPressed: () => widget.onOpenSemanticSearch?.call(null),
                ),
                if (widget.onOpenSplitWorkspace != null)
                  IconButton(
                    key: const ValueKey('split-reader-button'),
                    tooltip: 'Leitura em Tela Dividida',
                    visualDensity: VisualDensity.compact,
                    padding: actionPadding,
                    constraints: actionConstraints,
                    icon: const Icon(Icons.vertical_split_outlined),
                    onPressed: widget.onOpenSplitWorkspace,
                  ),
                IconButton(
                  tooltip: 'Modo Foco (Pomodoro)',
                  visualDensity: VisualDensity.compact,
                  padding: actionPadding,
                  constraints: actionConstraints,
                  icon: const Icon(Icons.timer_outlined),
                  onPressed: widget.onOpenFocusMode,
                ),
                IconButton(
                  tooltip: 'Sincronização em Nuvem',
                  visualDensity: VisualDensity.compact,
                  padding: actionPadding,
                  constraints: actionConstraints,
                  icon: const Icon(Icons.cloud_sync_outlined),
                  onPressed: widget.onOpenCloudSync,
                ),
                IconButton(
                  tooltip: 'Personalizar Curador',
                  visualDensity: VisualDensity.compact,
                  padding: actionPadding,
                  constraints: actionConstraints,
                  icon: const Icon(Icons.face_retouching_natural),
                  onPressed: widget.onOpenCuratorCustomization,
                ),
                IconButton(
                  key: const ValueKey('settings-button'),
                  tooltip: 'Configurações',
                  visualDensity: VisualDensity.compact,
                  padding: actionPadding,
                  constraints: actionConstraints,
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: _openSettings,
                ),
              ],
            ),
            body: WoodShelfBackground(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: ReadingDeskView(
                      inProgressBooks: inProgressBooks,
                      collectionBooks: collectionBooks,
                      animatePresentation: !showEntrance,
                      avatarConfig: avatarConfig,
                      wakeWordEnabled: settings.enableWakeWord,
                      wakeWordState: wakeState,
                      onResumeBook: widget.onOpenBook,
                      onBookActions: _openBookActions,
                      onActivateCurator: () => _openCuratorAssistant(),
                      onImportPdf: widget.onImportPdf,
                    ),
                  ),
                if (hasActiveFilter)
                  SliverToBoxAdapter(
                    child: _ActiveFilterStrip(
                      filter: filter,
                      datePreset: datePreset,
                      onClear: () {
                        ref
                            .read(dateFilterPresetProvider.notifier)
                            .setPreset(DateFilterPreset.all);
                        ref.read(bookFilterProvider.notifier).reset();
                      },
                    ),
                  ),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 6),
                    child: Text(
                      'Prateleiras do Acervo',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                ...groupsAsync.when(
                  data: (groups) {
                    if (groups.isEmpty) {
                      if (!hasActiveFilter) {
                        if (inProgressBooks.isNotEmpty) {
                          return const [
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'Todos os seus livros importados estão na Mesa de Leitura acima.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                          ];
                        }
                        return const [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _DecorativeEmptyShelfPlaceholder(),
                          ),
                        ];
                      }
                      return [
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Nenhum livro encontrado nas prateleiras.\nImporte um PDF ou ajuste os filtros acima.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ];
                    }
                    return [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                        sliver: SliverList.separated(
                          itemCount: groups.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 22),
                          itemBuilder: (context, index) {
                            return BookBlockCard(
                              group: groups[index],
                              onBookTap: widget.onOpenBook,
                              onBookActions: _openBookActions,
                              onRenameShelf: () => unawaited(
                                _renameShelf(groups[index].shelf),
                              ),
                            );
                          },
                        ),
                      ),
                    ];
                  },
                  loading: () => const [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                  error: (err, _) => [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text('Erro ao carregar estante: $err'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          floatingActionButton: widget.onImportPdf == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: widget.isImporting ? null : widget.onImportPdf,
                  icon: widget.isImporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add),
                  label: const Text('Importar PDF'),
                ),
          ),
        ),
        if (showEntrance)
          Positioned.fill(
            child: LibraryEntranceOverlay(
              avatarConfig: avatarConfig,
              onCompleted: () {
                if (mounted) {
                  setState(() => _entranceDismissed = true);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DecorativeEmptyShelfPlaceholder extends StatelessWidget {
  const _DecorativeEmptyShelfPlaceholder();

  static const _decorPalette = [
    Color(0xFF7C3238),
    Color(0xFF2F5D50),
    Color(0xFF2C4364),
    Color(0xFFB07D3B),
    Color(0xFF8E4A2D),
    Color(0xFF5A6B3F),
    Color(0xFF5D3B5E),
    Color(0xFF3E615B),
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 88),
        child: Container(
          key: const ValueKey('decorative-empty-shelf'),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          decoration: BoxDecoration(
            color: const Color(0xFF3B2415).withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF8C6642).withValues(alpha: 0.65),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 62,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < _decorPalette.length; i++)
                      Container(
                        width: 18.0 + (i % 3) * 3.0,
                        height: 44.0 + ((i * 5) % 16),
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        decoration: BoxDecoration(
                          color: _decorPalette[i],
                          borderRadius: BorderRadius.circular(2.5),
                          border: Border.all(
                            color: const Color(0xFF1F120A),
                            width: 0.8,
                          ),
                        ),
                        child: Align(
                          alignment: const Alignment(0, -0.65),
                          child: Container(
                            height: 2.5,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            color: const Color(0xFFE0B873)
                                .withValues(alpha: 0.78),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: const Color(0xFF7B502F),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Nenhum livro encontrado nas prateleiras.\nImporte um PDF para substituir os livros decorativos pelo seu acervo.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFFF6EFE2),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveFilterStrip extends StatelessWidget {
  const _ActiveFilterStrip({
    required this.filter,
    required this.datePreset,
    required this.onClear,
  });

  final BookFilter filter;
  final DateFilterPreset datePreset;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final labels = <String>[
      if (filter.onlyFavorites == true) 'Favoritos',
      if (filter.onlyToRead == true) 'Para Ler',
      if (filter.author != null) 'Autor: ${filter.author}',
      if (filter.seriesName != null) 'Série: ${filter.seriesName}',
      if (filter.tag != null) 'Assunto: ${filter.tag}',
      if (filter.keyword != null && filter.keyword!.trim().isNotEmpty)
        'Busca: "${filter.keyword!.trim()}"',
      if (filter.status != null) 'Status: ${filter.status!.storageValue}',
      if (datePreset != DateFilterPreset.all) datePreset.label,
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final text in labels)
            Chip(
              visualDensity: VisualDensity.compact,
              label: Text(text, style: const TextStyle(fontSize: 11)),
            ),
          ActionChip(
            avatar: const Icon(Icons.close, size: 15),
            label: const Text('Limpar', style: TextStyle(fontSize: 11)),
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}

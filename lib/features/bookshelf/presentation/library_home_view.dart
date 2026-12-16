import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/books_dao.dart';
import '../../curator_search/domain/curator_avatar_config.dart';
import '../../curator_search/domain/wake_word_engine.dart';
import '../../curator_search/presentation/curator_assistant_sheet.dart';
import '../../reader/application/reader_voice_channel.dart';
import '../../settings/presentation/settings_screen.dart';
import '../domain/library_filter_state.dart';
import 'library_entrance_screen.dart';
import '../domain/bookshelf_metrics.dart';
import '../domain/reception_scene.dart';
import 'widgets/book_actions_sheet.dart';
import 'widgets/library_filter_sheet.dart';
import 'widgets/reception_scene_view.dart';
import 'widgets/scene_zoom_page.dart';
import 'widgets/shelf_dialogs.dart';
import 'widgets/shelf_menu_sheet.dart';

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
    if (!mounted) return;
    // While a book is open, the question is about the book: the reader
    // answers it over the page.
    final reader = ref.read(readerVoiceChannelProvider);
    if (reader.hasReader) {
      reader.ask(detection.trailingCommand);
      return;
    }
    if (_assistantOpen) return;
    _openCuratorAssistant(
      initialCommand:
          detection.trailingCommand.isEmpty ? null : detection.trailingCommand,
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

  /// Long-press on a shelf of the hall: rename it or change its bookends.
  void _openShelfMenu(Shelf shelf) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) => Consumer(
          builder: (context, ref, _) {
            final settings = ref.watch(appSettingsProvider);
            return ShelfMenuSheet(
              shelfName: shelf.name,
              bookend: BookendStyle.resolve(shelf.id, settings.shelfBookends),
              onRename: () {
                Navigator.of(sheetContext).pop();
                unawaited(_renameShelf(shelf));
              },
              onBookend: (style) => unawaited(
                ref.read(appSettingsProvider.notifier).updateSettings(
                      settings.copyWith(
                        shelfBookends: {
                          ...settings.shelfBookends,
                          shelf.id: style.name,
                        },
                      ),
                    ),
              ),
            );
          },
        ),
      ),
    );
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
    final profile = ref.watch(curatorProfileProvider).value;
    final avatarConfig = profile != null
        ? CuratorAvatarConfig.fromJsonString(profile.avatarConfigJson)
        : const CuratorAvatarConfig();

    final hasActiveFilter = LibraryFilterState(
      filter: filter,
      datePreset: datePreset,
    ).hasActiveFilter;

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

    final shelfGroups = loadedGroups ?? const <BookshelfGroup>[];
    final sceneState =
        ReceptionSceneState.forReadingCount(inProgressBooks.length);
    final sceneArt =
        ReceptionScene.artAsset(avatarConfig.character, sceneState);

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
              extendBodyBehindAppBar: true,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                flexibleSpace: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x99000000), Color(0x00000000)],
                    ),
                  ),
                ),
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
              body: Stack(
                fit: StackFit.expand,
                children: [
                  ReceptionSceneView(
                    state: sceneState,
                    character: avatarConfig.character,
                    slots: ReceptionScene.placeShelves(shelfGroups),
                    readingBooks: inProgressBooks,
                    isImporting: widget.isImporting,
                    onImport: widget.onImportPdf,
                    onTapCharacter: () => _openCuratorAssistant(),
                    onRenameShelf: _openShelfMenu,
                    shelfBookends: settings.shelfBookends,
                    onOpenShelf: (slot, artRect, focus) => unawaited(
                      openSceneZoom(
                        context,
                        artAsset: sceneArt,
                        artRect: artRect,
                        focus: focus,
                        title: slot.label,
                        sections: (ref) {
                          final ids = {
                            for (final group in slot.groups) group.shelf.id,
                          };
                          final groups = ref
                                  .watch(bookshelfGroupsProvider)
                                  .asData
                                  ?.value ??
                              slot.groups;
                          return [
                            for (final group in groups)
                              if (ids.contains(group.shelf.id))
                                SceneZoomSection(
                                  title: group.shelf.name,
                                  shelf: group.shelf,
                                  books: group.books,
                                ),
                          ];
                        },
                        onOpenBook: widget.onOpenBook,
                        onBookActions: _openBookActions,
                        onRenameShelf: (shelf) =>
                            unawaited(_renameShelf(shelf)),
                      ),
                    ),
                    onOpenBook: widget.onOpenBook,
                    onBookActions: _openBookActions,
                  ),
                  if (hasActiveFilter)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: MediaQuery.paddingOf(context).top + kToolbarHeight,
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
                ],
              ),
              // Left corner, clear of the pile of books on the right.
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.startFloat,
              // On the welcome the button sits in the character's hand.
              floatingActionButton: widget.onImportPdf == null ||
                      sceneState == ReceptionSceneState.welcome
                  ? null
                  : FloatingActionButton.small(
                      key: const ValueKey('import-fab'),
                      tooltip: 'Importar PDF',
                      onPressed: widget.isImporting ? null : widget.onImportPdf,
                      child: widget.isImporting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add),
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

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/theme/reading_themes.dart';
import '../../../../core/database/app_database.dart';
import '../../../annotations/domain/ink_stroke.dart';
import '../../../bookshelf/presentation/widgets/red_ribbon_bookmark.dart';
import '../../../focus_mode/presentation/focus_session_sheet.dart';
import '../../../tts_audio/domain/tts_page_content.dart';
import '../../../tts_audio/presentation/tts_player_panel.dart';
import '../../application/reader_controller.dart';
import '../../domain/chapter_progress_calculator.dart';
import '../../domain/page_turn_mode.dart';
import '../../domain/pdf_page_crop_calculator.dart';
import '../../domain/reader_color_filter.dart';

/// Top/bottom reader chrome bars, floating S Pen dock, jump-back chip,
/// crop/split options, and inline continuous TTS panel.
class ReaderChrome extends ConsumerWidget {
  const ReaderChrome({
    super.key,
    required this.bookTitle,
    required this.controller,
    required this.isDoublePage,
    required this.ttsLoader,
    required this.onJumpToPage,
    required this.onStepSpread,
    required this.onOpenToc,
    required this.onResetZoom,
    this.onPopJumpBack,
    this.onOpenWordLookup,
    this.onAskCurator,
    this.onSelectPageTurnMode,
    this.onShowReadingGuide,
    this.onClose,
  });

  final String bookTitle;
  final ReaderController controller;
  final bool isDoublePage;
  final TtsPageContentLoader ttsLoader;
  final ValueChanged<int> onJumpToPage;
  final ValueChanged<int> onStepSpread;
  final VoidCallback onOpenToc;
  final VoidCallback onResetZoom;
  final VoidCallback? onPopJumpBack;
  final VoidCallback? onOpenWordLookup;

  /// Asks the curator about the page, as a teacher of the book's subject.
  final VoidCallback? onAskCurator;
  final ValueChanged<PageTurnMode>? onSelectPageTurnMode;
  final VoidCallback? onShowReadingGuide;
  final VoidCallback? onClose;

  Future<void> _toggleBookmark(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final dao = ref.read(bookmarksDaoProvider);
    final removed = await controller.toggleBookmark(isDoublePage: isDoublePage);
    if (removed.isEmpty) return;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Marcador removido.'),
          // It covers the page bar, so it must not wait to be dismissed.
          persist: false,
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () {
              for (final bookmark in removed) {
                unawaited(dao.restoreBookmark(bookmark.id));
              }
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarks =
        ref.watch(bookBookmarksProvider(controller.bookId)).value ??
            const <Bookmark>[];
    final focusState = ref.watch(focusSessionStateProvider).value;
    final isFocusActive = focusState?.isActive ?? false;

    return ListenableBuilder(
      listenable: Listenable.merge([
        controller,
        controller.toolState,
        controller.cropConfig,
        controller.backJumpTarget,
        controller.preferredTtsLanguage,
        controller.pageTurnModeNotifier,
      ]),
      builder: (context, _) {
        final profile = controller.colorProfile;
        final bgColor = AppPalettes.backgroundFor(profile);
        final isDark = profile == ReadingColorProfile.night ||
            profile == ReadingColorProfile.highContrast;
        final overlayFg =
            isDark ? const Color(0xFFEDE6D9) : AppPalettes.inkPrimary;
        final tools = controller.toolState.value;
        final isAnnotating = tools.toolMode != AnnotationToolMode.navigate;
        final crop = controller.cropConfig.value;
        final backTarget = controller.backJumpTarget.value;
        final chapterProgress = controller.currentChapterProgress;
        final visiblePages =
            controller.visiblePages(isDoublePage: isDoublePage);
        final isBookmarked =
            bookmarks.any((b) => visiblePages.contains(b.pageNumber));

        return Stack(
          fit: StackFit.expand,
          children: [
            if (isBookmarked && !controller.showOverlay)
              const Positioned(
                key: ValueKey('reader-bookmark-ribbon'),
                top: 0,
                right: 28,
                child: IgnorePointer(
                  child: RedRibbonBookmark(isSpineView: false),
                ),
              ),
            if (controller.showOverlay) ...[
              _TopReaderBar(
                title: bookTitle,
                foregroundColor: overlayFg,
                backgroundColor: bgColor.withValues(alpha: 0.92),
                colorProfile: profile,
                pageTurnMode: controller.pageTurnMode,
                isDoublePage: isDoublePage,
                isAnnotating: isAnnotating,
                isTtsOpen: controller.showTtsPanel,
                isFocusActive: isFocusActive,
                cropConfig: crop,
                onToggleAnnotationBar: () {
                  if (controller.toggleAnnotationBar()) {
                    ref.read(ttsHighlightProvider.notifier).set(null);
                  }
                },
                onToggleTts: () {
                  controller.toggleTtsPanel();
                  if (!controller.showTtsPanel) {
                    ref.read(ttsHighlightProvider.notifier).set(null);
                  }
                },
                onOpenFocus: () {
                  unawaited(
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) =>
                          FocusSessionSheet(bookId: controller.bookId),
                    ),
                  );
                },
                onSelectProfile: controller.setColorProfile,
                onToggleDoublePage: () =>
                    controller.toggleDoublePage(isDoublePage),
                onToggleAutoCrop: controller.toggleAutoCropMargins,
                onToggleSplitDoubleScan:
                    controller.toggleSplitDoubleScannedPages,
                onAdjustCropPadding: controller.setCropPaddingRatio,
                onOpenToc: onOpenToc,
                onResetZoom: onResetZoom,
                onOpenWordLookup: onOpenWordLookup,
                onAskCurator: onAskCurator,
                onSelectPageTurnMode:
                    onSelectPageTurnMode ?? controller.setPageTurnMode,
                onShowReadingGuide: onShowReadingGuide,
                onClose: onClose,
              ),
              _BottomReaderBar(
                currentPage: controller.currentPage,
                totalPages: controller.totalPages,
                chapterProgress: chapterProgress,
                foregroundColor: overlayFg,
                backgroundColor: bgColor.withValues(alpha: 0.92),
                onPreviousSpread: () => onStepSpread(-1),
                onNextSpread: () => onStepSpread(1),
                onPageChanged: onJumpToPage,
                isBookmarked: isBookmarked,
                onToggleBookmark: () =>
                    unawaited(_toggleBookmark(context, ref)),
              ),
            ],
            if (backTarget != null && onPopJumpBack != null)
              Positioned(
                left: 16,
                bottom: controller.showOverlay ? 86 : 20,
                child: ActionChip(
                  avatar: const Icon(Icons.undo_rounded, size: 17),
                  label: Text('Voltar p. ${backTarget.pageNumber}'),
                  backgroundColor: bgColor.withValues(alpha: 0.94),
                  onPressed: onPopJumpBack,
                ),
              ),
            if (isAnnotating)
              _AnnotationFloatingDock(
                toolMode: tools.toolMode,
                stylusOnlyMode: tools.stylusOnlyMode,
                inkColorHex: tools.inkColorHex,
                highlightColorHex: tools.highlightColorHex,
                strokeWidth: tools.strokeWidth,
                bottomOffset: controller.showOverlay ? 84 : 16,
                onSelectTool: controller.selectTool,
                onToggleStylusOnly: controller.toggleStylusOnly,
                onSelectInkColor: controller.selectInkColor,
                onSelectHighlightColor: controller.selectHighlightColor,
                onCycleStrokeWidth: controller.cycleStrokeWidth,
                onUndo: () => unawaited(controller.undoLastAnnotation()),
              ),
            if (controller.showTtsPanel)
              Positioned(
                left: 16,
                right: 16,
                bottom: controller.showOverlay ? 84 : 16,
                child: TtsPlayerPanel(
                  bookId: controller.bookId,
                  bookTitle: bookTitle,
                  currentPage: controller.currentPage,
                  totalPages: controller.totalPages,
                  loader: ttsLoader,
                  preferredLanguage: controller.preferredTtsLanguage.value,
                  initialTtsPage: controller.initialTtsPage,
                  initialTtsSegmentIndex: controller.initialTtsSegmentIndex,
                  onLanguageChanged: (lang) =>
                      unawaited(controller.setPreferredTtsLanguage(lang)),
                  onHighlightCurrentSegment:
                      controller.commitTtsSegmentHighlight,
                  onCreateStickyForCurrentSegment:
                      controller.createStickyNoteForTtsSegment,
                  onPageChanged: (page) {
                    if (page != controller.currentPage) {
                      onJumpToPage(page);
                    }
                  },
                  onClose: () {
                    ref.read(ttsHighlightProvider.notifier).set(null);
                    controller.closeTtsPanel();
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AnnotationFloatingDock extends StatelessWidget {
  const _AnnotationFloatingDock({
    required this.toolMode,
    required this.stylusOnlyMode,
    required this.inkColorHex,
    required this.highlightColorHex,
    required this.strokeWidth,
    required this.bottomOffset,
    required this.onSelectTool,
    required this.onToggleStylusOnly,
    required this.onSelectInkColor,
    required this.onSelectHighlightColor,
    required this.onCycleStrokeWidth,
    required this.onUndo,
  });

  final AnnotationToolMode toolMode;
  final bool stylusOnlyMode;
  final String inkColorHex;
  final String highlightColorHex;
  final double strokeWidth;
  final double bottomOffset;
  final ValueChanged<AnnotationToolMode> onSelectTool;
  final VoidCallback onToggleStylusOnly;
  final ValueChanged<String> onSelectInkColor;
  final ValueChanged<String> onSelectHighlightColor;
  final VoidCallback onCycleStrokeWidth;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomOffset,
      child: Center(
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(24),
          color: const Color(0xFFFAF6EE).withValues(alpha: 0.96),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ToolIcon(
                  icon: Icons.edit_rounded,
                  tooltip: 'S Pen Híbrida (Texto=Marca-texto, Margem=Tinta)',
                  selected: toolMode == AnnotationToolMode.hybridPen,
                  onTap: () => onSelectTool(AnnotationToolMode.hybridPen),
                ),
                _ToolIcon(
                  icon: Icons.auto_fix_normal_rounded,
                  tooltip: 'Borracha (ou botão lateral da S Pen)',
                  selected: toolMode == AnnotationToolMode.eraser,
                  onTap: () => onSelectTool(AnnotationToolMode.eraser),
                ),
                _ToolIcon(
                  icon: Icons.sticky_note_2_outlined,
                  tooltip: 'Inserir Post-it',
                  selected: toolMode == AnnotationToolMode.stickyNote,
                  onTap: () => onSelectTool(AnnotationToolMode.stickyNote),
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: const Text(
                    'Somente S Pen',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  selected: stylusOnlyMode,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => onToggleStylusOnly(),
                ),
                const SizedBox(width: 6),
                for (final hex in const ['#1E293B', '#9B2C2C', '#1D4ED8'])
                  _ColorDot(
                    hex: hex,
                    selected: inkColorHex == hex,
                    onTap: () => onSelectInkColor(hex),
                  ),
                const SizedBox(width: 4),
                for (final hex in const ['#FFE066', '#A7F3D0', '#FBCFE8'])
                  _ColorDot(
                    hex: hex,
                    selected: highlightColorHex == hex,
                    onTap: () => onSelectHighlightColor(hex),
                  ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(38, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  onPressed: onCycleStrokeWidth,
                  child: Text(
                    '${strokeWidth.toStringAsFixed(1)}px',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppPalettes.inkPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Desfazer última anotação',
                  icon: const Icon(Icons.undo_rounded, size: 19),
                  onPressed: onUndo,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolIcon extends StatelessWidget {
  const _ToolIcon({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor:
              selected ? AppPalettes.ribbonRed.withValues(alpha: 0.16) : null,
          foregroundColor:
              selected ? AppPalettes.ribbonRed : AppPalettes.inkPrimary,
        ),
        icon: Icon(icon, size: 20),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = parseAnnotationHexColor(hex);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 20,
        height: 20,
        margin: const EdgeInsets.symmetric(horizontal: 2.5),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.black : Colors.black26,
            width: selected ? 2.2 : 1.0,
          ),
        ),
      ),
    );
  }
}

class _TopReaderBar extends StatelessWidget {
  const _TopReaderBar({
    required this.title,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.colorProfile,
    required this.pageTurnMode,
    required this.isDoublePage,
    required this.isAnnotating,
    required this.isTtsOpen,
    required this.isFocusActive,
    required this.cropConfig,
    required this.onToggleAnnotationBar,
    required this.onToggleTts,
    required this.onOpenFocus,
    required this.onSelectProfile,
    required this.onSelectPageTurnMode,
    required this.onToggleDoublePage,
    required this.onToggleAutoCrop,
    required this.onToggleSplitDoubleScan,
    required this.onAdjustCropPadding,
    required this.onOpenToc,
    required this.onResetZoom,
    this.onOpenWordLookup,
    this.onAskCurator,
    this.onShowReadingGuide,
    this.onClose,
  });

  final String title;
  final Color foregroundColor;
  final Color backgroundColor;
  final ReadingColorProfile colorProfile;
  final PageTurnMode pageTurnMode;
  final bool isDoublePage;
  final bool isAnnotating;
  final bool isTtsOpen;
  final bool isFocusActive;
  final CropConfig cropConfig;
  final VoidCallback onToggleAnnotationBar;
  final VoidCallback onToggleTts;
  final VoidCallback onOpenFocus;
  final ValueChanged<ReadingColorProfile> onSelectProfile;
  final ValueChanged<PageTurnMode> onSelectPageTurnMode;
  final VoidCallback onToggleDoublePage;
  final VoidCallback onToggleAutoCrop;
  final VoidCallback onToggleSplitDoubleScan;
  final ValueChanged<double> onAdjustCropPadding;
  final VoidCallback onOpenToc;
  final VoidCallback onResetZoom;
  final VoidCallback? onOpenWordLookup;

  /// Asks the curator about the page, as a teacher of the book's subject.
  final VoidCallback? onAskCurator;
  final VoidCallback? onShowReadingGuide;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Material(
        color: backgroundColor,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: _CompactBarActions(
              child: Row(
                children: [
                  IconButton(
                    onPressed: onClose ?? () => Navigator.of(context).pop(),
                    icon: Icon(
                      onClose != null ? Icons.close : Icons.arrow_back,
                      color: foregroundColor,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: foregroundColor,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: isTtsOpen
                        ? 'Fechar narração'
                        : 'Ouvir em voz alta (TTS)',
                    onPressed: onToggleTts,
                    icon: Icon(
                      isTtsOpen ? Icons.headphones : Icons.headphones_outlined,
                      color:
                          isTtsOpen ? AppPalettes.ribbonRed : foregroundColor,
                    ),
                  ),
                  IconButton(
                    tooltip: isFocusActive
                        ? 'Modo Foco ativo'
                        : 'Modo Foco (Pomodoro)',
                    onPressed: onOpenFocus,
                    icon: Icon(
                      isFocusActive ? Icons.timer : Icons.timer_outlined,
                      color: isFocusActive
                          ? AppPalettes.ribbonRed
                          : foregroundColor,
                    ),
                  ),
                  IconButton(
                    tooltip: isAnnotating
                        ? 'Fechar barra S Pen'
                        : 'Anotações S Pen & Post-its',
                    onPressed: onToggleAnnotationBar,
                    icon: Icon(
                      isAnnotating ? Icons.draw : Icons.draw_outlined,
                      color: isAnnotating
                          ? AppPalettes.ribbonRed
                          : foregroundColor,
                    ),
                  ),
                  if (onOpenWordLookup != null)
                    IconButton(
                      tooltip: 'Dicionário & Perguntar ao Curador',
                      onPressed: onOpenWordLookup,
                      icon: Icon(Icons.menu_book_outlined,
                          color: foregroundColor),
                    ),
                  if (onAskCurator != null)
                    IconButton(
                      key: const ValueKey('reader-ask-curator'),
                      tooltip: 'Perguntar ao curador sobre esta página',
                      onPressed: onAskCurator,
                      icon: Icon(
                        Icons.record_voice_over_outlined,
                        color: foregroundColor,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Sumário, marcadores, anotações e busca',
                    onPressed: onOpenToc,
                    icon: Icon(Icons.toc, color: foregroundColor),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Leitura, Transição & Enquadramento',
                    icon: Icon(
                      Icons.crop_free_rounded,
                      color: (cropConfig.autoCropMargins ||
                              cropConfig.splitDoubleScannedPages)
                          ? AppPalettes.ribbonRed
                          : foregroundColor,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case 'turn_curl':
                          onSelectPageTurnMode(PageTurnMode.curl);
                        case 'turn_slide_horizontal':
                          onSelectPageTurnMode(PageTurnMode.slideHorizontal);
                        case 'turn_slide_vertical':
                          onSelectPageTurnMode(PageTurnMode.slideVertical);
                        case 'turn_none':
                          onSelectPageTurnMode(PageTurnMode.none);
                        case 'toggle_crop':
                          onToggleAutoCrop();
                        case 'toggle_split':
                          onToggleSplitDoubleScan();
                        case 'toggle_double':
                          onToggleDoublePage();
                        case 'pad_tight':
                          onAdjustCropPadding(0.01);
                        case 'pad_normal':
                          onAdjustCropPadding(0.025);
                        case 'pad_wide':
                          onAdjustCropPadding(0.055);
                        case 'reset_zoom':
                          onResetZoom();
                        case 'show_guide':
                          onShowReadingGuide?.call();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem<String>(
                        enabled: false,
                        height: 28,
                        child: Text(
                          'Transição de página',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      for (final mode in PageTurnMode.values)
                        CheckedPopupMenuItem<String>(
                          value: 'turn_${mode.storageValue}',
                          checked: pageTurnMode == mode,
                          child: Text(mode.label),
                        ),
                      const PopupMenuDivider(),
                      CheckedPopupMenuItem<String>(
                        value: 'toggle_crop',
                        checked: cropConfig.autoCropMargins,
                        child: const Text('Cortar margens brancas'),
                      ),
                      CheckedPopupMenuItem<String>(
                        value: 'toggle_split',
                        checked: cropConfig.splitDoubleScannedPages,
                        child: const Text('Dividir páginas duplas escaneadas'),
                      ),
                      CheckedPopupMenuItem<String>(
                        value: 'toggle_double',
                        checked: isDoublePage,
                        child: const Text('Visualização em página dupla'),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem<String>(
                        value: 'pad_tight',
                        child: Text('Margem justa (1%)'),
                      ),
                      const PopupMenuItem<String>(
                        value: 'pad_normal',
                        child: Text('Margem padrão (2,5%)'),
                      ),
                      const PopupMenuItem<String>(
                        value: 'pad_wide',
                        child: Text('Margem confortável (5,5%)'),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem<String>(
                        value: 'reset_zoom',
                        child: Text('Resetar zoom'),
                      ),
                      if (onShowReadingGuide != null)
                        const PopupMenuItem<String>(
                          value: 'show_guide',
                          child: Text('Guia de leitura'),
                        ),
                    ],
                  ),
                  PopupMenuButton<ReadingColorProfile>(
                    tooltip: 'Perfil de cor',
                    initialValue: colorProfile,
                    icon: Icon(Icons.palette_outlined, color: foregroundColor),
                    onSelected: onSelectProfile,
                    itemBuilder: (_) => [
                      for (final profile in ReadingColorProfile.values)
                        PopupMenuItem(
                          value: profile,
                          child: Text(ReaderColorFilter.labelFor(profile)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Narrows icon buttons when the pane is too small for the full action row,
/// so every action stays reachable on 360 dp phones and split panes.
class _CompactBarActions extends StatelessWidget {
  const _CompactBarActions({required this.child});

  static const double _fullRowWidth = 480;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _fullRowWidth) return child;
        return IconButtonTheme(
          data: IconButtonThemeData(
            style: IconButton.styleFrom(
              minimumSize: const Size(36, 48),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          child: child,
        );
      },
    );
  }
}

class _BottomReaderBar extends StatelessWidget {
  const _BottomReaderBar({
    required this.currentPage,
    required this.totalPages,
    required this.chapterProgress,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.onPreviousSpread,
    required this.onNextSpread,
    required this.onPageChanged,
    required this.isBookmarked,
    required this.onToggleBookmark,
  });

  final int currentPage;
  final int totalPages;
  final ChapterProgress? chapterProgress;
  final Color foregroundColor;
  final Color backgroundColor;
  final VoidCallback onPreviousSpread;
  final VoidCallback onNextSpread;
  final ValueChanged<int> onPageChanged;
  final bool isBookmarked;
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final safeCurrent = currentPage.clamp(1, safeTotal);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Material(
        color: backgroundColor,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (chapterProgress != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '${chapterProgress!.chapterTitle} · faltam ${chapterProgress!.pagesRemainingInChapter} p. no capítulo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: foregroundColor.withValues(alpha: 0.78),
                          ),
                    ),
                  ),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Página anterior',
                      onPressed: safeCurrent > 1 ? onPreviousSpread : null,
                      icon: Icon(Icons.chevron_left, color: foregroundColor),
                    ),
                    Text(
                      'p. $safeCurrent / $safeTotal',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: foregroundColor,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Expanded(
                      child: Slider(
                        min: 1,
                        max: safeTotal.toDouble(),
                        value: safeCurrent.toDouble(),
                        divisions: safeTotal > 1 ? safeTotal - 1 : null,
                        activeColor: AppPalettes.ribbonRed,
                        onChanged: (value) => onPageChanged(value.round()),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('btn-toggle-bookmark'),
                      tooltip:
                          isBookmarked ? 'Remover marcador' : 'Marcar página',
                      isSelected: isBookmarked,
                      onPressed: onToggleBookmark,
                      icon: Icon(
                        Icons.bookmark_border_rounded,
                        color: foregroundColor,
                      ),
                      selectedIcon: const Icon(
                        Icons.bookmark_rounded,
                        color: AppPalettes.ribbonRed,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Próxima página',
                      onPressed: safeCurrent < safeTotal ? onNextSpread : null,
                      icon: Icon(Icons.chevron_right, color: foregroundColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

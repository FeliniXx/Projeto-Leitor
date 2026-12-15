import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/books_dao.dart';
import '../../../../core/database/tables/tables.dart';
import '../../../sync/application/cloud_pdf_transfer_service.dart';
import '../../domain/bookshelf_metrics.dart';
import 'shelf_dialogs.dart';

/// Bottom sheet exposing per-book organization controls (reading status,
/// quick lists, shelf, series/volume, preferred TTS language), OCR/reindexing trigger,
/// split-screen opening, local PDF offloading, and soft deletion without
/// requiring `pdfrx`.
class BookActionsSheet extends ConsumerStatefulWidget {
  const BookActionsSheet({
    super.key,
    required this.item,
    this.onOpenInSplitScreen,
    this.onOffloadBook,
    this.onRunOcr,
  });

  final BookWithProgress item;
  final ValueChanged<BookWithProgress>? onOpenInSplitScreen;
  final Future<void> Function(BookWithProgress item)? onOffloadBook;
  final Future<void> Function(BookWithProgress item)? onRunOcr;

  @override
  ConsumerState<BookActionsSheet> createState() => _BookActionsSheetState();
}

class _BookActionsSheetState extends ConsumerState<BookActionsSheet> {
  late String _title = widget.item.book.title;
  late String? _author = widget.item.book.author;
  late bool _isFavorite = widget.item.book.isFavorite;
  late bool _isToRead = widget.item.book.isToRead;
  late bool _isCompleted = widget.item.status == ReadingStatus.completed;
  late String? _seriesName = widget.item.book.seriesName;
  late int? _seriesIndex = widget.item.book.seriesIndex;
  late String? _preferredTtsLang = widget.item.book.preferredTtsLanguage;
  late bool _isDownloaded = widget.item.book.isDownloaded;
  late String? _cloudProvider = widget.item.book.cloudProvider;
  late String? _cloudFileId = widget.item.book.cloudFileId;
  bool _busy = false;

  Future<void> _toggleFavorite(bool value) async {
    setState(() => _isFavorite = value);
    await ref.read(booksDaoProvider).updateBookOrganization(
          bookId: widget.item.book.id,
          isFavorite: value,
        );
  }

  Future<void> _toggleToRead(bool value) async {
    setState(() => _isToRead = value);
    await ref.read(booksDaoProvider).updateBookOrganization(
          bookId: widget.item.book.id,
          isToRead: value,
        );
  }

  Future<void> _toggleCompleted(bool value) async {
    setState(() => _isCompleted = value);
    await ref
        .read(booksDaoProvider)
        .setBookCompleted(widget.item.book.id, completed: value);
  }

  Future<void> _moveToShelf(List<Shelf> shelves, String? currentShelfId) async {
    final dao = ref.read(booksDaoProvider);
    final choice = await showShelfPicker(
      context,
      shelves: shelves,
      currentShelfId: currentShelfId,
    );
    if (choice == null) return;
    final newName = choice.newName;
    if (newName != null) {
      await dao.moveBookToNewShelf(widget.item.book.id, newName);
    } else {
      await dao.moveBookToShelf(widget.item.book.id, choice.shelfId!);
    }
  }

  Future<void> _editSeriesAndLanguage() async {
    final result = await showDialog<_SeriesLanguageEditResult>(
      context: context,
      builder: (_) => _SeriesLanguageDialog(
        initialSeriesName: _seriesName,
        initialSeriesIndex: _seriesIndex,
        initialTtsLanguage: _preferredTtsLang,
      ),
    );

    if (result != null && mounted) {
      await ref.read(booksDaoProvider).updateBookOrganization(
            bookId: widget.item.book.id,
            seriesName: result.seriesName,
            clearSeries: result.seriesName == null,
            seriesIndex: result.seriesIndex,
            preferredTtsLanguage: result.preferredTtsLanguage,
            clearPreferredTtsLanguage: result.preferredTtsLanguage == null,
          );
      if (mounted) {
        setState(() {
          _seriesName = result.seriesName;
          _seriesIndex = result.seriesName == null ? null : result.seriesIndex;
          _preferredTtsLang = result.preferredTtsLanguage;
        });
      }
    }
  }

  Future<void> _editTitleAndAuthor() async {
    final result = await showDialog<_MetadataEditResult>(
      context: context,
      builder: (_) => _MetadataEditDialog(
        initialTitle: _title,
        initialAuthor: _author,
      ),
    );
    if (result != null && mounted) {
      await ref.read(booksDaoProvider).updateBookMetadata(
            bookId: widget.item.book.id,
            title: result.title,
            author: result.author,
            clearAuthor: result.author == null,
          );
      if (mounted) {
        setState(() {
          _title = result.title;
          _author = result.author;
        });
      }
    }
  }

  Future<void> _handleOffload() async {
    final handler = widget.onOffloadBook;
    if (handler == null || _busy) return;

    final openIds = ref.read(openReaderBooksProvider);
    if (openIds.contains(widget.item.book.id)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Feche este livro no leitor antes de descarregá-lo.'),
        ),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      await handler(widget.item);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _handleRunOcr() async {
    final handler = widget.onRunOcr;
    if (handler == null || _busy) return;
    setState(() => _busy = true);
    try {
      await handler(widget.item);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _handleDownloadCloudPdf({bool bypassWifiOnly = false}) async {
    if (_busy) return;
    final service = ref.read(cloudPdfTransferServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final res = await service.downloadBookPdf(
        widget.item.book.id,
        bypassWifiOnly: bypassWifiOnly,
      );
      if (res.isSuccess) {
        if (mounted) {
          setState(() => _isDownloaded = true);
          Navigator.of(context).pop();
        }
        messenger.showSnackBar(SnackBar(content: Text(res.message)));
        return;
      }
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(res.message),
          action: res.outcome == CloudPdfTransferOutcome.waitingForWifi
              ? SnackBarAction(
                  label: 'Usar dados móveis',
                  onPressed: () => unawaited(
                    service.downloadBookPdf(
                      widget.item.book.id,
                      bypassWifiOnly: true,
                    ),
                  ),
                )
              : null,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleUploadCloudPdf({bool bypassWifiOnly = false}) async {
    if (_busy) return;
    final service = ref.read(cloudPdfTransferServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final res = await service.uploadBookPdf(
        widget.item.book.id,
        bypassWifiOnly: bypassWifiOnly,
      );
      if (!mounted) return;
      if (res.isSuccess) {
        setState(() {
          _cloudProvider = ref.read(activeCloudProviderTypeProvider)?.id ?? _cloudProvider;
          _cloudFileId = res.remoteFileId ?? _cloudFileId;
        });
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(res.message),
          action: res.outcome == CloudPdfTransferOutcome.waitingForWifi
              ? SnackBarAction(
                  label: 'Usar dados móveis',
                  onPressed: () => unawaited(
                    service.uploadBookPdf(
                      widget.item.book.id,
                      bypassWifiOnly: true,
                    ),
                  ),
                )
              : null,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleDelete() async {
    if (_busy) return;
    final openIds = ref.read(openReaderBooksProvider);
    if (openIds.contains(widget.item.book.id)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Feche este livro no leitor antes de removê-lo.'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover da estante?'),
        content: Text(
          'O livro "${widget.item.book.title}" será removido desta estante '
          '(com tombstone registrado para sincronização em nuvem).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete-book'),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _busy = true);
      await ref.read(booksDaoProvider).softDeleteBook(widget.item.book.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.item.book;
    final activeCloudType = ref.watch(activeCloudProviderTypeProvider);
    final transferStates =
        ref.watch(pdfTransferStatesProvider).asData?.value ?? const {};
    final transferState = transferStates[book.id];
    final isTransferring = _busy ||
        transferState?.phase == PdfTransferPhase.uploading ||
        transferState?.phase == PdfTransferPhase.downloading;
    final isBackedUpOnActive = activeCloudType != null &&
        _cloudProvider == activeCloudType.id &&
        _cloudFileId != null;

    final shelves = ref.watch(shelvesProvider).asData?.value ?? const [];
    final shelfId = BookshelfMetrics.primaryShelfId(
      bookId: book.id,
      shelves: shelves,
      links: ref.watch(bookShelfLinksProvider).asData?.value ?? const [],
    );
    final shelfName =
        shelves.where((s) => s.id == shelfId).firstOrNull?.name;

    final currentPage = widget.item.progress?.currentPage ?? 1;
    final readingTime = BookshelfMetrics.formatReadingTime(
      widget.item.progress?.totalReadingSeconds ?? 0,
    );
    final seriesLabel = _seriesName == null
        ? 'Definir série, volume ou idioma TTS'
        : _seriesIndex != null
            ? 'Série: $_seriesName • Vol. $_seriesIndex'
            : 'Série: $_seriesName';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_author ?? 'Autor desconhecido'} • '
                'p. $currentPage/${book.pageCount > 0 ? book.pageCount : '?'} • '
                '${_isDownloaded ? 'PDF offline' : 'Somente nuvem/offloaded'}'
                '${readingTime == null ? '' : ' • $readingTime lidos'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    key: const ValueKey('action-toggle-completed'),
                    label: const Text('Concluído'),
                    selected: _isCompleted,
                    onSelected: isTransferring
                        ? null
                        : (v) => unawaited(_toggleCompleted(v)),
                  ),
                  FilterChip(
                    key: const ValueKey('action-toggle-favorite'),
                    label: const Text('Favorito'),
                    selected: _isFavorite,
                    onSelected: isTransferring
                        ? null
                        : (v) => unawaited(_toggleFavorite(v)),
                  ),
                  FilterChip(
                    key: const ValueKey('action-toggle-to-read'),
                    label: const Text('Para ler'),
                    selected: _isToRead,
                    onSelected: isTransferring
                        ? null
                        : (v) => unawaited(_toggleToRead(v)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('action-edit-metadata'),
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Editar título e autor'),
                subtitle: Text(_author ?? 'Definir autor manualmente'),
                trailing: const Icon(Icons.edit_outlined, size: 18),
                onTap: isTransferring
                    ? null
                    : () => unawaited(_editTitleAndAuthor()),
              ),
              ListTile(
                key: const ValueKey('action-move-shelf'),
                leading: const Icon(Icons.shelves),
                title: const Text('Prateleira'),
                subtitle: Text(shelfName ?? 'Sem prateleira'),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: isTransferring
                    ? null
                    : () => unawaited(_moveToShelf(shelves, shelfId)),
              ),
              ListTile(
                key: const ValueKey('action-edit-series'),
                leading: const Icon(Icons.collections_bookmark_outlined),
                title: const Text('Série, Volume & Idioma TTS'),
                subtitle: Text(
                  _preferredTtsLang == null
                      ? seriesLabel
                      : '$seriesLabel • TTS: $_preferredTtsLang',
                ),
                trailing: const Icon(Icons.edit_outlined, size: 18),
                onTap: isTransferring
                    ? null
                    : () => unawaited(_editSeriesAndLanguage()),
              ),
              if (widget.onRunOcr != null && _isDownloaded)
                ListTile(
                  key: const ValueKey('action-run-ocr'),
                  leading: const Icon(Icons.document_scanner_outlined),
                  title: const Text('Executar OCR / Reindexar texto'),
                  subtitle: Text(
                    widget.item.book.indexingStatus ==
                            IndexingStatus.needsOcr.storageValue
                        ? 'PDF escaneado detectado — extrair texto offline'
                        : 'Reprocessar páginas escaneadas via OCR offline',
                  ),
                  trailing: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: isTransferring ? null : () => unawaited(_handleRunOcr()),
                ),
              if (!_isDownloaded)
                ListTile(
                  key: const ValueKey('action-download-pdf-cloud'),
                  leading: const Icon(Icons.cloud_download_outlined),
                  title: const Text('Baixar PDF da nuvem'),
                  subtitle: Text(
                    activeCloudType == null
                        ? 'Conecte sua conta na nuvem para baixar o PDF'
                        : 'Restaura o PDF via ${activeCloudType.label} (SHA-256)',
                  ),
                  trailing: isTransferring
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: isTransferring
                      ? null
                      : () => unawaited(_handleDownloadCloudPdf()),
                ),
              if (_isDownloaded && activeCloudType != null)
                ListTile(
                  key: const ValueKey('action-upload-pdf-cloud'),
                  leading: Icon(
                    isBackedUpOnActive
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_upload_outlined,
                  ),
                  title: Text(
                    isBackedUpOnActive
                        ? 'PDF salvo na nuvem'
                        : 'Enviar PDF para a nuvem',
                  ),
                  subtitle: Text(
                    isBackedUpOnActive
                        ? 'Disponível em ${activeCloudType.label} (${activeCloudType.storageScopeLabel})'
                        : 'Disponibilizar em outros aparelhos (${activeCloudType.storageScopeLabel})',
                  ),
                  trailing: isTransferring
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: isTransferring
                      ? null
                      : () => unawaited(_handleUploadCloudPdf()),
                ),
              if (widget.onOpenInSplitScreen != null && _isDownloaded)
                ListTile(
                  key: const ValueKey('action-open-split'),
                  leading: const Icon(Icons.vertical_split_outlined),
                  title: const Text('Abrir em Tela Dividida'),
                  subtitle: const Text(
                    'Comparar com outro livro ou capítulo lado a lado',
                  ),
                  onTap: isTransferring
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          widget.onOpenInSplitScreen!(widget.item);
                        },
                ),
              if (_isDownloaded && widget.onOffloadBook != null)
                ListTile(
                  key: const ValueKey('action-offload-pdf'),
                  leading: const Icon(Icons.sd_storage_outlined),
                  title: const Text('Descarregar PDF local (liberar espaço)'),
                  subtitle: const Text(
                    'Mantém capa, progresso, marcadores e anotações S Pen',
                  ),
                  onTap: isTransferring ? null : () => unawaited(_handleOffload()),
                ),
              const Divider(height: 1),
              ListTile(
                key: const ValueKey('action-delete-book'),
                leading: Icon(Icons.delete_outline, color: Colors.red.shade700),
                title: Text(
                  'Remover da estante',
                  style: TextStyle(color: Colors.red.shade700),
                ),
                onTap: isTransferring ? null : () => unawaited(_handleDelete()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetadataEditResult {
  const _MetadataEditResult({
    required this.title,
    this.author,
  });

  final String title;
  final String? author;
}

class _MetadataEditDialog extends StatefulWidget {
  const _MetadataEditDialog({
    required this.initialTitle,
    this.initialAuthor,
  });

  final String initialTitle;
  final String? initialAuthor;

  @override
  State<_MetadataEditDialog> createState() => _MetadataEditDialogState();
}

class _MetadataEditDialogState extends State<_MetadataEditDialog> {
  late final TextEditingController _titleCtrl =
      TextEditingController(text: widget.initialTitle);
  late final TextEditingController _authorCtrl =
      TextEditingController(text: widget.initialAuthor ?? '');

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar título e autor'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('field-book-title'),
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Título do livro',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('field-book-author'),
            controller: _authorCtrl,
            decoration: const InputDecoration(
              labelText: 'Autor(a)',
              hintText: 'Ex.: Ítalo Marsili',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('btn-save-book-metadata'),
          onPressed: () {
            final cleanTitle = _titleCtrl.text.trim();
            final cleanAuthor = _authorCtrl.text.trim();
            Navigator.of(context).pop(
              _MetadataEditResult(
                title: cleanTitle.isEmpty ? widget.initialTitle : cleanTitle,
                author: cleanAuthor.isEmpty ? null : cleanAuthor,
              ),
            );
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

class _SeriesLanguageEditResult {
  const _SeriesLanguageEditResult({
    this.seriesName,
    this.seriesIndex,
    this.preferredTtsLanguage,
  });

  final String? seriesName;
  final int? seriesIndex;
  final String? preferredTtsLanguage;
}

class _SeriesLanguageDialog extends StatefulWidget {
  const _SeriesLanguageDialog({
    this.initialSeriesName,
    this.initialSeriesIndex,
    this.initialTtsLanguage,
  });

  final String? initialSeriesName;
  final int? initialSeriesIndex;
  final String? initialTtsLanguage;

  @override
  State<_SeriesLanguageDialog> createState() => _SeriesLanguageDialogState();
}

class _SeriesLanguageDialogState extends State<_SeriesLanguageDialog> {
  late final TextEditingController _seriesCtrl =
      TextEditingController(text: widget.initialSeriesName ?? '');
  late final TextEditingController _indexCtrl = TextEditingController(
    text: widget.initialSeriesIndex?.toString() ?? '',
  );
  late final TextEditingController _langCtrl =
      TextEditingController(text: widget.initialTtsLanguage ?? '');

  @override
  void dispose() {
    _seriesCtrl.dispose();
    _indexCtrl.dispose();
    _langCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Série, Volume & Idioma TTS'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('field-series-name'),
            controller: _seriesCtrl,
            decoration: const InputDecoration(
              labelText: 'Nome da série / coleção',
              hintText: 'Ex.: Crônicas de Duna',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('field-series-index'),
            controller: _indexCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Volume (número)',
              hintText: 'Ex.: 1',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('field-tts-lang'),
            controller: _langCtrl,
            decoration: const InputDecoration(
              labelText: 'Idioma preferido do TTS',
              hintText: 'Ex.: pt-BR, en-US',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('btn-save-book-org'),
          onPressed: () {
            final rawSeries = _seriesCtrl.text.trim();
            final rawIndex = int.tryParse(_indexCtrl.text.trim());
            final rawLang = _langCtrl.text.trim();
            Navigator.of(context).pop(
              _SeriesLanguageEditResult(
                seriesName: rawSeries.isEmpty ? null : rawSeries,
                seriesIndex: rawSeries.isEmpty ? null : rawIndex,
                preferredTtsLanguage: rawLang.isEmpty ? null : rawLang,
              ),
            );
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

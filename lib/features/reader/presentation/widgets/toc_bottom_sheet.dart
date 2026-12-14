import 'package:material_ui/material_ui.dart';

import '../../domain/chapter_progress_calculator.dart';
import '../../domain/pdf_toc_extractor.dart';

/// Modal sheet displaying the hierarchical table of contents (from PDF outline,
/// printed TOC parsing, or typographic text-hierarchy inspection).
///
/// Kept free of `package:pdfrx` imports so VM widget tests run cleanly.
class TocBottomSheet extends StatelessWidget {
  const TocBottomSheet({
    super.key,
    required this.entries,
    required this.onSelectPage,
    this.source = TocSource.embedded,
    this.isLoading = false,
    this.onReanalyze,
  });

  final List<ChapterOutlineEntry> entries;
  final TocSource source;
  final bool isLoading;
  final VoidCallback? onReanalyze;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      key: const ValueKey('toc-bottom-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sumário do Livro',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        source.label,
                        key: const ValueKey('toc-source-label'),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (onReanalyze != null)
                  IconButton(
                    key: const ValueKey('btn-reanalyze-toc'),
                    tooltip: 'Reanalisar sumário',
                    onPressed: isLoading ? null : onReanalyze,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                IconButton(
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Analisando estrutura de capítulos...'),
                ],
              ),
            )
          else if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Nenhum sumário embutido ou estrutura de capítulos identificada neste PDF.',
                    textAlign: TextAlign.center,
                  ),
                  if (onReanalyze != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: onReanalyze,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Tentar analisar novamente'),
                    ),
                  ],
                ],
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return ListTile(
                    contentPadding: EdgeInsets.only(
                      left: 20.0 + (entry.depth.clamp(0, 4) * 16.0),
                      right: 20,
                    ),
                    title: Text(
                      entry.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: entry.depth == 0
                          ? const TextStyle(fontWeight: FontWeight.w600)
                          : null,
                    ),
                    trailing: Text(
                      'p. ${entry.startPage}',
                      style: theme.textTheme.bodySmall,
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      onSelectPage(entry.startPage);
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

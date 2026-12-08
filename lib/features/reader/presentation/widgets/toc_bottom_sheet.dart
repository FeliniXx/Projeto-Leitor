import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

/// Modal sheet displaying the PDF's hierarchical table of contents (outline).
class TocBottomSheet extends StatelessWidget {
  const TocBottomSheet({
    super.key,
    required this.nodes,
    required this.onSelectPage,
  });

  final List<PdfOutlineNode> nodes;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    final flattened = _flatten(nodes, 0);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Sumário do Livro',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (flattened.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Este PDF não possui sumário embutido.'),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: flattened.length,
                itemBuilder: (context, index) {
                  final entry = flattened[index];
                  final page = entry.node.dest?.pageNumber;
                  return ListTile(
                    contentPadding: EdgeInsets.only(
                      left: 20.0 + (entry.depth * 16.0),
                      right: 20,
                    ),
                    title: Text(
                      entry.node.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: page != null
                        ? Text(
                            'p. $page',
                            style: Theme.of(context).textTheme.bodySmall,
                          )
                        : null,
                    onTap: page == null
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            onSelectPage(page);
                          },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  List<_FlatOutlineEntry> _flatten(List<PdfOutlineNode> items, int depth) {
    final result = <_FlatOutlineEntry>[];
    for (final node in items) {
      result.add(_FlatOutlineEntry(node: node, depth: depth));
      if (node.children.isNotEmpty) {
        result.addAll(_flatten(node.children, depth + 1));
      }
    }
    return result;
  }
}

class _FlatOutlineEntry {
  const _FlatOutlineEntry({required this.node, required this.depth});

  final PdfOutlineNode node;
  final int depth;
}

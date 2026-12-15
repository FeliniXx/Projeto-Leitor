import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';

/// Where to move a book: an existing shelf, or a new one to be created.
typedef ShelfChoice = ({String? shelfId, String? newName});

/// Asks for a shelf name. Returns `null` when cancelled or left unchanged.
Future<String?> showShelfNameDialog(
  BuildContext context, {
  required String title,
  required List<Shelf> shelves,
  String initialName = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ShelfNameDialog(
      title: title,
      initialName: initialName,
      takenNames: {
        for (final shelf in shelves)
          if (shelf.name != initialName) shelf.name.trim().toLowerCase(),
      },
    ),
  );
}

/// Lets the user pick the shelf of a book, or name a new one.
Future<ShelfChoice?> showShelfPicker(
  BuildContext context, {
  required List<Shelf> shelves,
  required String? currentShelfId,
}) async {
  const newShelf = '';
  final picked = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Mover para'),
      children: [
        for (final shelf in shelves)
          ListTile(
            key: ValueKey('pick-shelf-${shelf.id}'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: Text(shelf.name),
            selected: shelf.id == currentShelfId,
            trailing: shelf.id == currentShelfId
                ? const Icon(Icons.check_rounded)
                : null,
            onTap: () => Navigator.of(context).pop(shelf.id),
          ),
        ListTile(
          key: const ValueKey('pick-new-shelf'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          title: const Text('Nova prateleira'),
          trailing: const Icon(Icons.add_rounded),
          onTap: () => Navigator.of(context).pop(newShelf),
        ),
      ],
    ),
  );
  if (picked == null || picked == currentShelfId) return null;
  if (picked != newShelf) return (shelfId: picked, newName: null);
  if (!context.mounted) return null;

  final name = await showShelfNameDialog(
    context,
    title: 'Nova prateleira',
    shelves: shelves,
  );
  return name == null ? null : (shelfId: null, newName: name);
}

class _ShelfNameDialog extends StatefulWidget {
  const _ShelfNameDialog({
    required this.title,
    required this.initialName,
    required this.takenNames,
  });

  final String title;
  final String initialName;
  final Set<String> takenNames;

  @override
  State<_ShelfNameDialog> createState() => _ShelfNameDialogState();
}

class _ShelfNameDialogState extends State<_ShelfNameDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Dê um nome à prateleira');
    } else if (widget.takenNames.contains(name.toLowerCase())) {
      setState(() => _error = 'Já existe uma prateleira com esse nome');
    } else {
      Navigator.of(context).pop(name == widget.initialName ? null : name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('field-shelf-name'),
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: 'Nome', errorText: _error),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Salvar')),
      ],
    );
  }
}

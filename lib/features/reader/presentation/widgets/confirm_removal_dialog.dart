import 'package:material_ui/material_ui.dart';

/// Asks before removing something from the reader lists.
Future<bool> confirmRemoval(
  BuildContext context, {
  required String title,
  required String description,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(description, maxLines: 6, overflow: TextOverflow.ellipsis),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Remover'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

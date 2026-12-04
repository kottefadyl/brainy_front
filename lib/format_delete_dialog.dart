// T59: delete a data format. The API refuses it while entries or other parts of the collection use it.
import 'package:flutter/material.dart';

import 'app_strings.dart';
import 'collections_api.dart';

/// Returns the updated collection once the data format is deleted, or null.
Future<BrainyCollection?> showFormatDeleteDialog(BuildContext context, {required CollectionsApi api, required BrainyCollection collection, required BrainyFormat format, required int entryCount}) =>
    showDialog<BrainyCollection>(context: context, builder: (_) => _FormatDeleteDialog(api: api, collection: collection, format: format, entryCount: entryCount));

class _FormatDeleteDialog extends StatefulWidget {
  const _FormatDeleteDialog({required this.api, required this.collection, required this.format, required this.entryCount});
  final CollectionsApi api;
  final BrainyCollection collection;
  final BrainyFormat format;
  final int entryCount;

  @override
  State<_FormatDeleteDialog> createState() => _FormatDeleteDialogState();
}

class _FormatDeleteDialogState extends State<_FormatDeleteDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    setState(() { _busy = true; _error = null; });
    try {
      final updated = await widget.api.removeFormat(widget.collection.id, widget.format.id);
      if (mounted) Navigator.of(context).pop(updated);
    } catch (error) {
      if (mounted) setState(() { _error = AppStrings.of(context).error(error); _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fr = AppStrings.of(context).isFrench;
    final theme = Theme.of(context);
    final last = widget.collection.formats.length <= 1;
    final count = widget.entryCount;
    final blocked = last || count > 0;
    final message = last
        ? (fr ? 'Une collection garde au moins un format de données. Ajoutez-en un autre avant de supprimer celui-ci.' : 'A collection keeps at least one data format. Add another one before deleting this one.')
        : count > 0
            ? (fr ? 'Ce format de données a encore $count ${count == 1 ? 'entrée' : 'entrées'}. Supprimez-les d’abord : aucune donnée n’est effacée avec un format de données.' : 'This data format still has $count ${count == 1 ? 'entry' : 'entries'}. Delete them first: no data is erased with a data format.')
            : (fr ? 'Le format de données et ses champs seront supprimés. Il n’a aucune entrée. Cette action ne peut pas être annulée.' : 'The data format and its fields will be deleted. It has no entries. This cannot be undone.');
    return AlertDialog(
      title: Text(fr ? 'Supprimer « ${widget.format.name} » ?' : 'Delete “${widget.format.name}”?'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(message),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: theme.colorScheme.error))),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(fr ? 'Annuler' : 'Cancel')),
        if (!blocked)
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error, foregroundColor: theme.colorScheme.onError),
            onPressed: _busy ? null : _delete,
            child: Text(_busy ? (fr ? 'Suppression…' : 'Deleting…') : (fr ? 'Supprimer le format de données' : 'Delete data format')),
          ),
      ],
    );
  }
}

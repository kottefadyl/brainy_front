// T59: access of one person to a shared collection: a preset, or custom permissions on entries and data formats.
import 'package:flutter/material.dart';

import 'collection_permissions.dart';

class MemberAccessPicker extends StatefulWidget {
  const MemberAccessPicker({super.key, required this.permissions, required this.personName, required this.french, required this.onChanged, this.allowNone = false, this.enabled = true});

  /// null: no access (only offered when [allowNone]).
  final List<String>? permissions;
  final String personName;
  final bool french, allowNone, enabled;
  final ValueChanged<List<String>?> onChanged;

  @override
  State<MemberAccessPicker> createState() => _MemberAccessPickerState();
}

class _MemberAccessPickerState extends State<MemberAccessPicker> {
  bool _custom = false;

  void _choose(AccessPreset? preset) {
    if (preset == null) { setState(() => _custom = false); widget.onChanged(null); return; }
    if (preset == AccessPreset.custom) { setState(() => _custom = true); if (widget.permissions == null) widget.onChanged(const []); return; }
    setState(() => _custom = false);
    widget.onChanged(presetPermissions[preset]!);
  }

  void _toggle(String permission, bool on) {
    final current = widget.permissions ?? const <String>[];
    widget.onChanged(on ? [...current, permission] : [for (final item in current) if (item != permission) item]);
  }

  @override
  Widget build(BuildContext context) {
    final fr = widget.french;
    final theme = Theme.of(context);
    final permissions = widget.permissions;
    final preset = permissions == null ? null : _custom ? AccessPreset.custom : presetOf(permissions);
    Widget group(String title, List<String> list) => Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
      SizedBox(width: 132, child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
      for (final permission in list)
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: widget.enabled ? () => _toggle(permission, !(permissions?.contains(permission) ?? false)) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Checkbox(value: permissions?.contains(permission) ?? false, onChanged: widget.enabled ? (on) => _toggle(permission, on ?? false) : null),
              Text(permissionLabel(permission, fr)),
              const SizedBox(width: 8),
            ]),
          ),
        ),
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownButtonFormField<AccessPreset?>(
        key: ValueKey('access-${widget.personName}-$preset'),
        isExpanded: true,
        initialValue: preset,
        decoration: InputDecoration(labelText: fr ? 'Accès de ${widget.personName}' : 'Access for ${widget.personName}', isDense: true),
        items: [
          if (widget.allowNone) DropdownMenuItem(value: null, child: Text(fr ? 'Aucun accès' : 'No access')),
          for (final value in AccessPreset.values) DropdownMenuItem(value: value, child: Text('${presetLabel(value, fr)}${value == AccessPreset.custom ? '…' : ''}')),
        ],
        onChanged: widget.enabled ? _choose : null,
      ),
      if (preset == AccessPreset.custom)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
          decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .5), borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            group(fr ? 'Entrées' : 'Entries', entryPermissions),
            group(fr ? 'Formats de données' : 'Data formats', formatPermissions),
            Text(fr ? 'Sans case cochée, la personne lit seulement.' : 'With no box ticked, the person can only read.', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
          ]),
        ),
    ]);
  }
}

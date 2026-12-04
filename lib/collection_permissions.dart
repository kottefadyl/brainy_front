// T59: what a person a collection is shared with may change (entries, data formats).
// Same rules as the API (`memberPermissions`) and the web (`lib/permissions.ts`).
import 'collections_api.dart';

const addEntries = 'ADD_ENTRIES', editEntries = 'EDIT_ENTRIES', deleteEntries = 'DELETE_ENTRIES';
const addFormats = 'ADD_FORMATS', editFormats = 'EDIT_FORMATS', deleteFormats = 'DELETE_FORMATS';
const entryPermissions = [addEntries, editEntries, deleteEntries];
const formatPermissions = [addFormats, editFormats, deleteFormats];
const allPermissions = [...entryPermissions, ...formatPermissions];

/// Presets for beginners; anything else is "custom".
enum AccessPreset { reader, entries, all, custom }

const presetPermissions = {AccessPreset.reader: <String>[], AccessPreset.entries: entryPermissions, AccessPreset.all: allPermissions};

/// A read-and-write member saved before T59 keeps the three entry permissions.
List<String> memberPermissions(BrainyCollectionRole role, List<String> stored) {
  if (role == BrainyCollectionRole.owner) return allPermissions;
  if (role == BrainyCollectionRole.reader) return const [];
  return stored.isEmpty ? entryPermissions : [for (final item in allPermissions) if (stored.contains(item)) item];
}

/// My permissions in a collection: everything in my own collections.
List<String> myPermissions(BrainyCollection collection, String userId) {
  if (collection.sharedBy == null) return allPermissions;
  final member = collection.members.where((item) => item.userId == userId).firstOrNull;
  return member == null ? const [] : memberPermissions(member.role, member.permissions);
}

AccessPreset presetOf(List<String> permissions) {
  bool same(List<String> list) => list.length == permissions.length && list.every(permissions.contains);
  if (same(const [])) return AccessPreset.reader;
  if (same(entryPermissions)) return AccessPreset.entries;
  if (same(allPermissions)) return AccessPreset.all;
  return AccessPreset.custom;
}

String presetLabel(AccessPreset preset, bool fr) => switch (preset) {
  AccessPreset.reader => fr ? 'Lecture seule' : 'Read only',
  AccessPreset.entries => fr ? 'Lecture et écriture' : 'Read and write',
  AccessPreset.all => fr ? 'Entrées et formats de données' : 'Entries and data formats',
  AccessPreset.custom => fr ? 'Personnalisé' : 'Custom',
};

String permissionLabel(String permission, bool fr) => switch (permission) {
  addEntries || addFormats => fr ? 'Ajouter' : 'Add',
  editEntries || editFormats => fr ? 'Modifier' : 'Modify',
  _ => fr ? 'Supprimer' : 'Delete',
};

/// One sentence that says what the person can do.
String describePermissions(List<String> permissions, bool fr) {
  if (permissions.isEmpty) return fr ? 'Vous pouvez consulter et copier les entrées, sans les modifier.' : 'You can view and copy entries, without changing them.';
  List<String> verbs(List<String> list) => [for (final item in list) if (permissions.contains(item)) permissionLabel(item, fr).toLowerCase()];
  String join(List<String> words) => words.length < 2 ? words.join() : '${words.sublist(0, words.length - 1).join(', ')} ${fr ? 'et' : 'and'} ${words.last}';
  final parts = [
    if (verbs(entryPermissions).isNotEmpty) '${join(verbs(entryPermissions))} ${fr ? 'des entrées' : 'entries'}',
    if (verbs(formatPermissions).isNotEmpty) '${join(verbs(formatPermissions))} ${fr ? 'des formats de données' : 'data formats'}',
  ];
  final owner = permissions.any(formatPermissions.contains)
      ? (fr ? 'Le nom de la collection et le partage restent gérés par le propriétaire.' : 'The owner keeps the collection name and sharing.')
      : (fr ? 'La structure reste gérée par le propriétaire.' : 'The owner keeps managing the structure.');
  return '${fr ? 'Vous pouvez' : 'You can'} ${parts.join(fr ? ' ; ' : '; ')}. $owner';
}

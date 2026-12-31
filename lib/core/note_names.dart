final RegExp _extension = RegExp(r'\.md$', caseSensitive: false);

/// A note's name based on [base] that none of [taken] (filenames) already
/// uses: "Ideas", then "Ideas 2", "Ideas 3". Without the extension, and case
/// aside: "Ideas" and "ideas" read as the same note. The desk's
/// `shared/utils/noteNames.ts`.
String uniqueNoteName(Iterable<String> taken, String base) {
  final cleaned = base.replaceAll(_extension, '').replaceAll('/', '-').replaceAll(RegExp(r'\.+'), '.').trim();
  final name = cleaned.isEmpty ? 'Note' : cleaned;
  final used = {for (final t in taken) t.replaceAll(_extension, '').toLowerCase()};
  if (!used.contains(name.toLowerCase())) return name;
  var n = 2;
  while (used.contains('$name $n'.toLowerCase())) {
    n++;
  }
  return '$name $n';
}

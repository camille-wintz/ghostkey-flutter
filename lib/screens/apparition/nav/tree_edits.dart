import '../../../server/dto/projects.dart';

// Pure edits to the chapter tree and the note list, for the panel's writes.

List<String> chapterFilenamesInTree(List<ChaptersListEntry> tree) =>
    chaptersInTree(tree).map((d) => d.filename).toList();

/// Matches the desktop's chapter naming ("Chapter N.md"): the server puts the
/// number right for where the chapter lands.
String nextChapterFilename(Iterable<String> existing) {
  final taken = existing.toSet();
  for (var n = taken.length + 1; ; n++) {
    final candidate = 'Chapter $n.md';
    if (!taken.contains(candidate)) return candidate;
  }
}

/// Matches the desktop's note naming ("Note N.md").
String nextNoteFilename(Iterable<String> existing) {
  final taken = existing.toSet();
  for (var n = 1; ; n++) {
    final candidate = 'Note $n.md';
    if (!taken.contains(candidate)) return candidate;
  }
}

/// The tree with [doc] last in the folder [folderId] — a folder's own +.
/// A folder no longer in the tree puts it last in the book instead.
List<ChaptersListEntry> appendChapterToFolder(List<ChaptersListEntry> tree, String folderId, DocumentSummary doc) {
  if (!tree.any((e) => e is ChapterGroup && e.id == folderId)) return [...tree, doc];
  return [
    for (final entry in tree)
      switch (entry) {
        ChapterGroup(:final id) when id == folderId => entry.withChapters([...entry.chapters, doc]),
        _ => entry,
      },
  ];
}

/// The tree with one document gone. A folder emptied by it stays: the
/// author made it, and a delete is not a request to lose it. The server
/// soft-deletes the document and leaves the tree to the client.
List<ChaptersListEntry> removeDocumentFromTree(List<ChaptersListEntry> tree, String documentId) => [
  for (final entry in tree)
    switch (entry) {
      DocumentSummary() => entry.id == documentId ? null : entry,
      ChapterGroup() => entry.withChapters(entry.chapters.where((d) => d.id != documentId).toList()),
    },
].nonNulls.toList();

/// The folder with this id, or null once it is out of the tree.
ChapterGroup? folderById(List<ChaptersListEntry> tree, String folderId) =>
    tree.whereType<ChapterGroup>().where((g) => g.id == folderId).firstOrNull;

/// The folder a chapter sits in, or null outside them all.
String? folderIdOf(List<ChaptersListEntry> tree, String documentId) =>
    tree.whereType<ChapterGroup>().where((g) => g.chapters.any((d) => d.id == documentId)).firstOrNull?.id;

/// The tree with [doc] moved last into [folderId], or out of its folder to
/// the place just after it — the nearest spot in reading order.
List<ChaptersListEntry> moveDocumentToFolder(List<ChaptersListEntry> tree, DocumentSummary doc, String? folderId) {
  final from = folderIdOf(tree, doc.id);
  if (from == folderId) return tree;
  final rest = removeDocumentFromTree(tree, doc.id);
  if (folderId != null) return appendChapterToFolder(rest, folderId, doc);
  return [
    for (final entry in rest) ...[entry, if (entry is ChapterGroup && entry.id == from) doc],
  ];
}

/// The tree with [doc] moved into [folder], a new one that stands where the
/// chapter was — or just after the folder it came out of.
List<ChaptersListEntry> moveDocumentToNewFolder(
  List<ChaptersListEntry> tree,
  DocumentSummary doc,
  ({String id, String name}) folder,
) {
  final group = ChapterGroup(id: folder.id, name: folder.name, chapters: [doc]);
  return [
    for (final entry in moveDocumentToFolder(tree, doc, null))
      entry is DocumentSummary && entry.id == doc.id ? group : entry,
  ];
}

List<ChaptersListEntry> renameFolderInTree(List<ChaptersListEntry> tree, String folderId, String name) => [
  for (final entry in tree)
    entry is ChapterGroup && entry.id == folderId
        ? ChapterGroup(id: entry.id, name: name, chapters: entry.chapters)
        : entry,
];

/// The tree with a folder gone and its chapters standing in its place.
List<ChaptersListEntry> dissolveFolder(List<ChaptersListEntry> tree, String folderId) => [
  for (final entry in tree)
    if (entry is ChapterGroup && entry.id == folderId) ...entry.chapters else entry,
];

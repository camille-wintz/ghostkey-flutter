import 'package:flutter/foundation.dart';

import '../../../core/chapter_reorder.dart';
import '../../../core/chapter_search.dart';
import '../../../core/ids.dart';
import '../../../server/dto/projects.dart';
import '../../../server/projects/api.dart';
import 'tree_edits.dart';

/// What the list remembers between opens, and every write it makes.
///
/// Lives in the room, above its pages: the folded folders and an order that
/// has not landed yet. Owned once so the two rows that can lift (chapters,
/// notes) and the writes that follow a drop have one place to agree on what
/// is pending.
///
/// Reorders are optimistic without a cache to patch: the moved order is held
/// here and drawn in place of the server's until the server's own read has
/// caught up — a draft version at or past the one the write landed on, or a
/// note order that matches. A refused write drops the held order and
/// refetches, which puts the list back the way the server has it.
class ChapterNavState extends ChangeNotifier {
  ChapterNavState({required this.projectId, required this.refreshProject, required this.onChaptersNamed});

  final String projectId;

  /// Drop the project read so it refetches. The list never reads stale.
  final void Function() refreshProject;

  /// A tree write landed, and the chapters it held now carry these names by id.
  final void Function(List<ChaptersListEntry> before, Map<String, String> names) onChaptersNamed;

  Future<DraftSummary> _writeTree(ProjectFull data, List<ChaptersListEntry> chapters, {int? baseVersion}) async {
    final before = chaptersOf(data);
    final draft = await patchDraftChapters(projectId, data.project.activeDraftId, chapters, baseVersion: baseVersion);
    onChaptersNamed(before, draft.chapterNames);
    return draft;
  }

  final Set<String> _collapsed = {};
  List<ChaptersListEntry>? _optimisticChapters;
  int _landedDraftVersion = 0;
  List<DocumentSummary>? _optimisticNotes;
  bool _pending = false;

  /// A write is in flight. A second lift meanwhile would be made against a
  /// draft version the first write is about to move, and be refused.
  bool get pending => _pending;

  bool isCollapsed(String folderId) => _collapsed.contains(folderId);

  void toggleFolder(String folderId) {
    if (!_collapsed.remove(folderId)) _collapsed.add(folderId);
    notifyListeners();
  }

  /// The chapter tree to draw: the held order until the server has it.
  List<ChaptersListEntry> chaptersOf(ProjectFull data) {
    final held = _optimisticChapters;
    if (held == null) return data.chapters;
    if (data.draft.version >= _landedDraftVersion) {
      _optimisticChapters = null;
      return data.chapters;
    }
    return held;
  }

  /// The draft version a reorder is made against — the landed one while the
  /// held order stands, or a quick second drag would be refused as stale.
  int draftVersionOf(ProjectFull data) => _optimisticChapters != null && data.draft.version < _landedDraftVersion
      ? _landedDraftVersion
      : data.draft.version;

  List<DocumentSummary> notesOf(ProjectFull data) {
    final held = _optimisticNotes;
    if (held == null) return data.notes;
    if (_sameOrder(held, data.notes)) {
      _optimisticNotes = null;
      return data.notes;
    }
    return held;
  }

  static bool _sameOrder(List<DocumentSummary> a, List<DocumentSummary> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  /// A chapter row dropped at a new slot: the row it lands under decides which
  /// folder it is in, if any.
  Future<void> moveChapter(ProjectFull data, List<ChapterListRow> rows, int from, int to) async {
    if (from == to) return;
    await _rearrange(data, moveChapterRow(chaptersOf(data), rows, from, to, isCollapsed));
  }

  String? _newFolder;

  /// The folder just made, once: the list that takes it scrolls to it.
  String? takeNewFolder() {
    final id = _newFolder;
    _newFolder = null;
    return id;
  }

  /// A new folder, empty, last in the book.
  Future<void> createFolder(ProjectFull data, String name) {
    final id = _newFolder = newId();
    return _rearrange(data, [...chaptersOf(data), ChapterGroup(id: id, name: name, chapters: const [])]);
  }

  /// Move to: into a folder, or out of them all with null.
  Future<void> moveToFolder(ProjectFull data, DocumentSummary doc, String? folderId) =>
      _rearrange(data, moveDocumentToFolder(chaptersOf(data), doc, folderId));

  Future<void> moveToNewFolder(ProjectFull data, DocumentSummary doc, String name) =>
      _rearrange(data, moveDocumentToNewFolder(chaptersOf(data), doc, (id: newId(), name: name)));

  Future<void> renameFolder(ProjectFull data, String folderId, String name) =>
      _rearrange(data, renameFolderInTree(chaptersOf(data), folderId, name));

  /// The folder goes; its chapters stay, in its place.
  Future<void> deleteFolder(ProjectFull data, String folderId) =>
      _rearrange(data, dissolveFolder(chaptersOf(data), folderId));

  /// Rewrite the active draft's tree, against the tree as it is drawn, and
  /// draw it at once. Throws the server's refusal.
  Future<void> _rearrange(ProjectFull data, List<ChaptersListEntry> chapters) async {
    final base = draftVersionOf(data);
    _optimisticChapters = chapters;
    // Held until the write's version is read back. Before it lands that
    // version is unknown, but it is past the base; the last landing (or 0)
    // is one the read already has, and would drop the held order at once —
    // the moved row blinking back to its old slot until the refetch.
    _landedDraftVersion = base + 1;
    _pending = true;
    notifyListeners();
    try {
      final draft = await _writeTree(data, chapters, baseVersion: base);
      _landedDraftVersion = draft.version;
    } catch (_) {
      _optimisticChapters = null;
      rethrow;
    } finally {
      _pending = false;
      refreshProject();
      notifyListeners();
    }
  }

  /// A note row dropped at a new slot rewrites the project's note order.
  Future<void> moveNote(ProjectFull data, int from, int to) async {
    if (from == to) return;
    final notes = moveItem(notesOf(data), from, to);
    _optimisticNotes = notes;
    _pending = true;
    notifyListeners();
    try {
      await patchProject(projectId, notes: notes);
    } catch (_) {
      _optimisticNotes = null;
      rethrow;
    } finally {
      _pending = false;
      refreshProject();
      notifyListeners();
    }
  }

  /// Chapter ordering lives on the active draft, not the project: append the
  /// freshly created document to the existing order and persist it via the
  /// drafts PATCH. With [inFolder] — a folder's own foot — it goes last in
  /// that folder. Returns the new chapter's filename.
  Future<String> createChapter(ProjectFull data, {String? inFolder}) async {
    final chapters = chaptersOf(data);
    final filename = nextChapterFilename(chapterFilenamesInTree(chapters));
    final document = await createDocument(projectId, kind: DocumentKind.chapter, filename: filename);
    final next = inFolder == null
        ? [...chapters, document.summary]
        : appendChapterToFolder(chapters, inFolder, document.summary);
    final draft = await _writeTree(data, next);
    refreshProject();
    return draft.chapterNames[document.id] ?? filename;
  }

  /// Same shape as chapters: append to the existing note order and persist
  /// it; the server rebuilds its internal note_order from this.
  Future<String> createNote(ProjectFull data) async {
    final notes = notesOf(data);
    final filename = nextNoteFilename(notes.map((n) => n.filename));
    final document = await createDocument(projectId, kind: DocumentKind.note, filename: filename);
    await patchProject(projectId, notes: [...notes, document.summary]);
    refreshProject();
    return filename;
  }

  /// Returns the filename the document now has.
  Future<String> rename(DocumentSummary doc, String title) async {
    final renamed = await renameDocument(projectId, doc.id, '$title.md');
    refreshProject();
    return renamed.filename;
  }

  /// The server soft-deletes and leaves the tree to the client.
  Future<void> deleteChapter(ProjectFull data, DocumentSummary doc) async {
    await deleteDocument(projectId, doc.id);
    await _writeTree(data, removeDocumentFromTree(chaptersOf(data), doc.id), baseVersion: draftVersionOf(data));
    _optimisticChapters = null;
    refreshProject();
  }

  /// The book's tree moved under the list — a version of the book or a deleted
  /// chapter came back. A held order belongs to the tree before it, and a new
  /// draft counts its versions from one, so it would never be let go.
  void treeReplaced() {
    _optimisticChapters = null;
    _optimisticNotes = null;
    _landedDraftVersion = 0;
    refreshProject();
    notifyListeners();
  }

  Future<void> deleteNote(ProjectFull data, DocumentSummary doc) async {
    await deleteDocument(projectId, doc.id);
    await patchProject(projectId, notes: notesOf(data).where((n) => n.id != doc.id).toList());
    _optimisticNotes = null;
    refreshProject();
  }
}

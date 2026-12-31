import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

// On-disk safety net under the autosave loop. A draft file exists only while a
// document has edits the server hasn't confirmed: it is written (debounced)
// while dirty and deleted the moment a flush lands, so on a process kill the
// unflushed text survives to the next launch. `baseVersion` records the server
// content revision the draft was typed against — restore only applies when the
// server still holds that revision, because a bump means another client wrote
// in between and last-write-wins says the server wins.
//
// The words that lose are set aside, in a file of their own the autosave never
// writes over, and stay on this phone until the author puts them back.

class DocumentDraft {
  const DocumentDraft({required this.content, required this.baseVersion, required this.savedAt});
  final String content;
  final int baseVersion;

  /// Milliseconds since the epoch.
  final int savedAt;

  Map<String, dynamic> toJson() => {'content': content, 'baseVersion': baseVersion, 'savedAt': savedAt};

  static DocumentDraft? fromJson(dynamic json) {
    if (json is! Map) return null;
    final content = json['content'];
    final baseVersion = json['baseVersion'];
    if (content is! String || baseVersion is! int) return null;
    final savedAt = json['savedAt'];
    return DocumentDraft(content: content, baseVersion: baseVersion, savedAt: savedAt is int ? savedAt : 0);
  }
}

/// Words that lost their place on the page to another device's.
class WordsSetAside {
  const WordsSetAside({required this.id, required this.draft});

  /// The name of the file holding them.
  final String id;
  final DocumentDraft draft;
}

/// `<documents dir>/drafts/<projectId>_<documentId>.json`, and
/// `<projectId>_<documentId>.aside-<n>.json` for each set aside. The root is
/// injectable so a test can point it at a temp directory.
class DraftJournal {
  DraftJournal({Future<Directory> Function()? root}) : _root = root ?? _defaultRoot;

  final Future<Directory> Function() _root;

  static Future<Directory> _defaultRoot() async =>
      Directory('${(await getApplicationDocumentsDirectory()).path}${Platform.pathSeparator}drafts');

  Future<File> _file(String projectId, String documentId) async {
    final dir = await _root();
    return File('${dir.path}${Platform.pathSeparator}${projectId}_$documentId.json');
  }

  Future<void> write(String projectId, String documentId, DocumentDraft draft) async {
    try {
      final file = await _file(projectId, documentId);
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(draft.toJson()), flush: true);
    } catch (e) {
      // Best-effort — the interval flush is still running; losing the journal
      // only narrows the crash window back to what it was before.
      debugPrint('[autosave] draft journal write failed: $e');
    }
  }

  Future<DocumentDraft?> read(String projectId, String documentId) async {
    try {
      final file = await _file(projectId, documentId);
      if (!await file.exists()) return null;
      return DocumentDraft.fromJson(jsonDecode(await file.readAsString()));
    } catch (e) {
      debugPrint('[autosave] draft journal read failed: $e');
      return null;
    }
  }

  /// Move the draft out of the autosave's way. A rename, so there is no
  /// moment with the words in neither file. False when it could not be done.
  Future<bool> setAside(String projectId, String documentId) async {
    try {
      final file = await _file(projectId, documentId);
      await file.rename(_asidePath(file.parent, projectId, documentId));
      return true;
    } catch (e) {
      debugPrint('[autosave] setting the draft aside failed: $e');
      return false;
    }
  }

  /// Set [draft] aside itself. Throws when it could not be: the caller is
  /// about to write over the only other copy.
  Future<void> keepAside(String projectId, String documentId, DocumentDraft draft) async {
    final held = await listAside(projectId, documentId);
    if (held.any((h) => h.draft.content == draft.content)) return;
    final dir = await _root();
    await dir.create(recursive: true);
    await File(_asidePath(dir, projectId, documentId)).writeAsString(jsonEncode(draft.toJson()), flush: true);
  }

  /// What was set aside from this document, newest first.
  Future<List<WordsSetAside>> listAside(String projectId, String documentId) async {
    final found = <WordsSetAside>[];
    try {
      final dir = await _root();
      if (!await dir.exists()) return found;
      await for (final entry in dir.list()) {
        final name = entry.uri.pathSegments.last;
        if (entry is! File || !name.startsWith('${projectId}_$documentId.aside-')) continue;
        final draft = await _parse(entry);
        if (draft != null) found.add(WordsSetAside(id: name, draft: draft));
      }
    } catch (e) {
      debugPrint('[autosave] reading what was set aside failed: $e');
    }
    return found..sort((a, b) => b.id.compareTo(a.id));
  }

  Future<void> dropAside(WordsSetAside words) async {
    try {
      await File('${(await _root()).path}${Platform.pathSeparator}${words.id}').delete();
    } catch (e) {
      debugPrint('[autosave] dropping what was set aside failed: $e');
    }
  }

  static String _asidePath(Directory dir, String projectId, String documentId) =>
      '${dir.path}${Platform.pathSeparator}${projectId}_$documentId.aside-${DateTime.now().microsecondsSinceEpoch}.json';

  static Future<DocumentDraft?> _parse(File file) async {
    try {
      return DocumentDraft.fromJson(jsonDecode(await file.readAsString()));
    } catch (e) {
      debugPrint('[autosave] ${file.path} is not a draft: $e');
      return null;
    }
  }

  Future<void> delete(String projectId, String documentId) async {
    try {
      final file = await _file(projectId, documentId);
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('[autosave] draft journal delete failed: $e');
    }
  }
}

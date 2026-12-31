import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../server/bible/api.dart';
import '../server/errors.dart';
import '../share/share_file.dart';

/// The series' world bible as a file on the phone. Two taps where the desk
/// has one: the first makes the file, the second says where it goes. A file
/// already made is kept while the sheet is open.
class BibleExport extends ChangeNotifier {
  BibleExport(this.projectId, {this.fetch = exportBible});
  final String projectId;
  final Future<BibleFile> Function(String projectId, BibleExportFormat format) fetch;

  final _files = <BibleExportFormat, BibleFile>{};
  var _format = BibleExportFormat.obsidian;
  var _busy = false;
  var _disposed = false;
  String? _error;

  BibleExportFormat get format => _format;
  bool get busy => _busy;
  String? get error => _error;
  BibleFile? get file => _files[_format];

  void pick(BibleExportFormat format) {
    _format = format;
    _error = null;
    notifyListeners();
  }

  Future<void> make() => _run('make', () async {
    final format = _format;
    _files[format] = await fetch(projectId, format);
  });

  Future<void> share() => _run('share', () async {
    final file = this.file;
    if (file != null) await shareFile(file.bytes, name: file.name, mimeType: file.format.mimeType);
  });

  Future<void> save() => _run('save', () async {
    final file = this.file;
    if (file == null) return;
    await FilePicker.saveFile(
      fileName: file.name,
      bytes: file.bytes,
      mimeType: file.format.mimeType,
      dialogTitle: 'Save the export',
    );
  });

  Future<void> _run(String what, Future<void> Function() step) async {
    if (_busy) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await step();
    } catch (e) {
      debugPrint('[bibleExport] $what failed: $e');
      _error = e is ServerError ? messageFor(e) : 'That did not work just now. Try again in a moment.';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

import '../server/wisp/api.dart';
import '../share/file_name.dart';
import '../share/share_file.dart';
import 'providers.dart';

const String _docxType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

/// Shares the chapters the editor read as a Word document, each note in the
/// margin a comment on its passage. [name] is the file, without its extension.
Future<void> shareCommentsDocx(CritiqueKey critique, {required String name}) async {
  final bytes = await getAnalysisDocx(critique.projectId, critique.analysis, chapter: critique.chapter);
  await shareFile(bytes, name: safeFileName('$name.docx'), mimeType: _docxType);
}

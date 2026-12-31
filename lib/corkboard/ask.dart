import '../chat/arrival.dart';
import '../server/chat/api.dart';
import '../server/dto/corkboard.dart';
import 'block_face.dart';

/// How much of a block names the conversation it opens.
const _titleChars = 60;

/// "Ask about this" on a board: a fresh conversation with the block quoted in
/// the composer, for the author to write their question after — the desk's
/// `useAskAboutPin`. On a research board it is a research conversation (the
/// web to search, the book read only) and the page the block came from rides
/// under the quote.
Future<ChatArrival> askAbout(String projectId, BlockFace face, {ResearchRun? run}) async {
  final source = face.source?.url;
  final String draft;
  final String title;
  if (face.isPicture) {
    draft = ['About this picture from my board, “${face.title}”:', if (source != null) 'Source: $source'].join('\n');
    title = face.title;
  } else {
    final quoted = [
      if (face.title.isNotEmpty) face.title,
      face.body,
    ].join('\n').trim().split('\n').map((l) => '> $l').join('\n');
    draft = [
      'About this from my board:',
      '',
      quoted,
      if (source != null) ...['', 'Source: $source'],
    ].join('\n');
    title = [face.title, face.body].where((s) => s.isNotEmpty).join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }
  final session = await createSession(projectId, title: _short(title), workMode: run == null ? null : 'research');
  return ChatArrival(sessionId: session.id, draft: draft);
}

/// "Ask the board": a fresh research conversation with the question sent. It
/// reads the book, the boards' sources and the web, and can draw a board from
/// what it finds.
Future<ChatArrival> askTheBoard(String projectId, String question) async {
  final session = await createSession(
    projectId,
    title: _short(question.replaceAll(RegExp(r'\s+'), ' ')),
    workMode: 'research',
  );
  return ChatArrival(sessionId: session.id, ask: question);
}

String _short(String title) => title.length > _titleChars ? '${title.substring(0, _titleChars - 1)}…' : title;

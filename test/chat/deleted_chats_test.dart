import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/chat/conversation.dart';
import 'package:ghostkey/chat/models.dart';
import 'package:ghostkey/chat/providers.dart';
import 'package:ghostkey/screens/phantom/chat_screen.dart';
import 'package:ghostkey/screens/phantom/delete_chat_dialog.dart';
import 'package:ghostkey/server/dto/chat.dart';
import 'package:ghostkey/server/dto/chat_conversation.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/realtime.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/server/ws.dart';

// The chat trash: what is in it, and bringing one back into the room.

const _stamp = '2026-12-30T10:00:00Z';

class _SilentFeed implements RealtimeFeed {
  @override
  Stream<ProjectChangeEvent> project(String projectId) => const Stream.empty();
  @override
  Stream<void> get resyncs => const Stream.empty();
  @override
  void wake() {}
}

/// The server's two lists, and the restore that moves a chat between them.
class _Server extends ConversationApi {
  final live = <String>[];
  final deleted = <String>['The lighthouse'];
  bool refuses = false;

  @override
  Future<void> restore(String projectId, String sessionId) async {
    if (refuses) throw Exception('offline');
    deleted.remove(sessionId);
    live.insert(0, sessionId);
  }

  @override
  Future<ChatConversation> read(String projectId, String sessionId) async => ChatConversation.fromJson({
    'session': {
      'id': sessionId,
      'title': sessionId,
      'version': 1,
      'project_id': projectId,
      'work_mode': 'manuscript',
      'created_at': _stamp,
      'updated_at': _stamp,
    },
    'status': 'idle',
    'messages': <Object>[],
  });
}

Future<void> _openRoom(WidgetTester tester, _Server server, {bool Function()? listFails}) async {
  final project = ProjectFull.fromJson({
    'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
    'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
    'chapters': <Object>[],
    'notes': <Object>[],
    'assets': <Object>[],
  });
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        projectProvider('p').overrideWith((ref) async => project),
        chatSessionsProvider('p').overrideWith(
          (ref) async => (
            sessions: [
              for (final id in server.live)
                ChatSessionSummary.fromJson({'id': id, 'title': id, 'status': 'idle', 'updated_at': _stamp}),
            ],
            emptyBook: false,
          ),
        ),
        deletedChatsProvider('p').overrideWith((ref) async {
          if (listFails?.call() ?? false) throw Exception('offline');
          return [
            for (final id in server.deleted)
              DeletedChatSession.fromJson({'id': id, 'title': id, 'message_count': 12, 'deleted_at': _stamp}),
          ];
        }),
        quotaProvider.overrideWith((ref) async => throw StateError('no server')),
        chatModelsProvider.overrideWith((ref) => null),
        realtimeProvider.overrideWithValue(_SilentFeed()),
        conversationApiProvider.overrideWithValue(server),
      ],
      child: const MaterialApp(
        home: Scaffold(body: ChatScreen(projectId: 'p')),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// With no chat saved the room is on a new one, whose name unfolds the list.
Future<void> _openTrash(WidgetTester tester) async {
  await tester.tap(find.text('Phantom Memory'));
  await _settle(tester);
  await tester.tap(find.text('Archive'));
  await _settle(tester);
}

void main() {
  testWidgets('restoring a chat opens it and puts it back in the list', (tester) async {
    final server = _Server();
    await _openRoom(tester, server);
    await _openTrash(tester);
    expect(find.textContaining('12 messages'), findsOneWidget);
    await tester.tap(find.text('The lighthouse'));
    await _settle(tester);

    expect(find.text('ARCHIVE'), findsNothing);
    final container = ProviderScope.containerOf(tester.element(find.byType(ChatScreen)));
    expect(container.read(conversationProvider('p')).sessionId, 'The lighthouse');
    expect(find.text('The lighthouse'), findsWidgets, reason: 'its name is in the bar');

    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('NEW CONVERSATION'), findsOneWidget);
    expect(find.text('The lighthouse'), findsOneWidget);
  });

  testWidgets('a restore that fails says so and keeps the chat there', (tester) async {
    final server = _Server()..refuses = true;
    await _openRoom(tester, server);
    await _openTrash(tester);
    await tester.tap(find.text('The lighthouse'));
    await _settle(tester);
    expect(find.textContaining('Could not restore the chat.'), findsOneWidget);
    expect(find.text('The lighthouse'), findsOneWidget);

    server.refuses = false;
    await tester.tap(find.text('The lighthouse'));
    await _settle(tester);
    expect(server.live, ['The lighthouse']);
  });

  testWidgets('says when there is nothing deleted', (tester) async {
    await _openRoom(tester, _Server()..deleted.clear());
    await _openTrash(tester);
    expect(find.text('No chat has been deleted.'), findsOneWidget);
  });

  testWidgets('a list that will not load can be tried again', (tester) async {
    var down = true;
    await _openRoom(tester, _Server(), listFails: () => down);
    await _openTrash(tester);
    expect(find.textContaining('Could not load your deleted chats.'), findsOneWidget);
    down = false;
    await tester.tap(find.text('TRY AGAIN'));
    await _settle(tester);
    expect(find.text('The lighthouse'), findsOneWidget);
  });

  testWidgets('the delete dialog says where the chat goes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => confirmDeleteChat(context, title: 'The lighthouse'),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await _settle(tester);
    expect(find.textContaining('moves to the Archive'), findsOneWidget);
    expect(find.textContaining('cannot be recovered'), findsNothing);
  });
}

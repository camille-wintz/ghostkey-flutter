import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/chat/conversation.dart';
import 'package:ghostkey/chat/models.dart';
import 'package:ghostkey/chat/providers.dart';
import 'package:ghostkey/chat/work_modes.dart';
import 'package:ghostkey/screens/phantom/chat_screen.dart';
import 'package:ghostkey/screens/phantom/phantom_scene.dart';
import 'package:ghostkey/server/dto/chat.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/providers.dart';

// The chat room opens on its list, and back from a chat is the list. With
// nothing to list it opens on a new chat, and back leaves the room.

class _QuietConversation extends ConversationNotifier {
  _QuietConversation() : super('p');

  @override
  ConversationState build() => const ConversationState();

  @override
  void newChat() => state = const ConversationState();

  @override
  Future<void> selectSession(String id) async => state = ConversationState(sessionId: id);
}

Future<void> _openWith(WidgetTester tester, ChatSessionList Function() list) async {
  final project = ProjectFull.fromJson({
    'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
    'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
    'chapters': <Object>[],
    'notes': <Object>[],
    'assets': <Object>[],
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        projectProvider('p').overrideWith((ref) async => project),
        chatSessionsProvider('p').overrideWith((ref) async => list()),
        deletedChatsProvider('p').overrideWith((ref) async => const []),
        quotaProvider.overrideWith((ref) async => throw StateError('no server')),
        chatModelsProvider.overrideWith((ref) => null),
        conversationProvider('p').overrideWith(_QuietConversation.new),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: ChatScreen(projectId: 'p')),
              ),
            ),
            child: const Text('the book'),
          ),
        ),
      ),
    ),
  );
  await _enter(tester);
}

Future<void> _enter(WidgetTester tester) async {
  await tester.tap(find.text('the book'));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  const question = 'What is this conversation for?';
  final saved = ChatSessionSummary.fromJson({
    'id': 's1',
    'title': 'The lighthouse',
    'status': 'idle',
    'updated_at': '2026-12-30T10:00:00Z',
  });

  testWidgets('with no saved chats it opens on the question, and back leaves the room', (tester) async {
    await _openWith(tester, () => (sessions: const [], emptyBook: false));
    expect(find.text(question), findsOneWidget);
    expect(find.text('No saved chats yet.'), findsNothing);
    await _back(tester);
    expect(find.byType(ChatScreen), findsNothing);
  });

  testWidgets('a chat saved from there stays open, and back is then the list', (tester) async {
    var sessions = <ChatSessionSummary>[];
    await _openWith(tester, () => (sessions: sessions, emptyBook: false));
    final container = ProviderScope.containerOf(tester.element(find.byType(ChatScreen)));
    sessions = [saved];
    container.invalidate(chatSessionsProvider('p'));
    await tester.pump();
    await tester.pump();
    expect(find.text(question), findsOneWidget);
    await _back(tester);
    expect(find.text('The lighthouse'), findsOneWidget);
  });

  testWidgets('a list kept from an earlier visit is read again before it counts as empty', (tester) async {
    var sessions = <ChatSessionSummary>[];
    await _openWith(tester, () => (sessions: sessions, emptyBook: false));
    await _back(tester);
    sessions = [saved];
    await _enter(tester);
    expect(find.text(question), findsNothing);
    expect(find.text('The lighthouse'), findsOneWidget);
  });

  testWidgets('an empty book, which has no question to ask, opens on its list', (tester) async {
    await _openWith(tester, () => (sessions: const [], emptyBook: true));
    expect(find.text('No saved chats yet.'), findsOneWidget);
  });

  testWidgets('opens on the chats, and back from one returns to them', (tester) async {
    final project = ProjectFull.fromJson({
      'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
      'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
      'chapters': <Object>[],
      'notes': <Object>[],
      'assets': <Object>[],
    });
    final session = ChatSessionSummary.fromJson({
      'id': 's1',
      'title': 'The lighthouse',
      'status': 'idle',
      'updated_at': '2026-12-30T10:00:00Z',
      'created_at': '2026-12-30T10:00:00Z',
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectProvider('p').overrideWith((ref) async => project),
          chatSessionsProvider('p').overrideWith((ref) async => (sessions: [session], emptyBook: false)),
          quotaProvider.overrideWith((ref) async => throw StateError('no server')),
          chatModelsProvider.overrideWith((ref) => null),
          conversationProvider('p').overrideWith(_QuietConversation.new),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ChatScreen(projectId: 'p')),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Phantom Memory'), findsOneWidget);
    expect(find.text('BOOK'), findsOneWidget);

    Finder button() => find.text('NEW CONVERSATION');
    expect(button(), findsOneWidget);

    await tester.tap(find.text('The lighthouse'));
    await tester.pump();
    expect(button(), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Phantom Memory'), findsOneWidget);

    // A new one opens on the question under the room's picture.
    await tester.tap(button());
    await tester.pump();
    expect(button(), findsNothing);
    expect(find.byType(PhantomScene), findsOneWidget);
    expect(find.text('Phantom Memory'), findsOneWidget);
    expect(find.text('BOOK'), findsOneWidget);
    expect(find.text('What is this conversation for?'), findsOneWidget);

    // The picture goes with the question.
    final door = find.text(workModeChoice(ChatWorkMode.manuscript).label);
    await tester.ensureVisible(door);
    await tester.pump();
    await tester.tap(door);
    await tester.pump();
    expect(find.text('What is this conversation for?'), findsNothing);
    expect(find.byType(PhantomScene), findsNothing);
  });
}

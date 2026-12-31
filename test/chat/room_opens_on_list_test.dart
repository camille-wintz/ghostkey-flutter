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

// The chat room opens on its list, and back from a chat is the list.

class _QuietConversation extends ConversationNotifier {
  _QuietConversation() : super('p');

  @override
  ConversationState build() => const ConversationState();

  @override
  void newChat({({String id, String name})? plan}) => state = const ConversationState();

  @override
  Future<void> selectSession(String id) async => state = ConversationState(sessionId: id);
}

void main() {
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
          workPlansProvider('p').overrideWith((ref) async => const []),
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

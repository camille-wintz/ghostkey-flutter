import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/chat/api.dart';
import 'package:ghostkey/server/dto/chat.dart';

void main() {
  test('a view this app does not know reads as nothing open', () {
    expect(ChatView.fromJson({'kind': 'séance'}), isNull);
    // Work plans are gone, and an old conversation may still name one.
    expect(ChatView.fromJson({'kind': 'work_plan', 'id': 'p1'}), isNull);
  });

  test('a first message carries its view; a later one does not', () {
    const view = ChatView(kind: ChatViewKind.board, id: 'b1', title: 'Act two');
    final first = sendMessageBody(id: 'm1', text: 'Go', manuscript: 'write', view: view);
    expect(first['view'], {'kind': 'board', 'id': 'b1', 'title': 'Act two'});
    expect(first.containsKey('session_id'), isFalse);
    final later = sendMessageBody(id: 'm2', sessionId: 's', text: 'Go', manuscript: 'write', view: view);
    expect(later.keys, containsAll(['id', 'session_id', 'text', 'manuscript', 'views']));
    expect(later.containsKey('view'), isFalse);
  });
}

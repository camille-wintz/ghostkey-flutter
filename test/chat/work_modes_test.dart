import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/chat/work_modes.dart';
import 'package:ghostkey/server/dto/chat.dart';

void main() {
  test('names the server reads but no longer returns land where it reads them', () {
    expect(ChatWorkMode.fromWire('story'), ChatWorkMode.manuscript);
    expect(ChatWorkMode.fromWire('get_started'), ChatWorkMode.plot);
    expect(ChatWorkMode.fromWire('research'), ChatWorkMode.research);
    expect(ChatWorkMode.fromWire(null), isNull);
    expect(ChatWorkMode.fromWire('something_new'), isNull);
  });

  test('the picker offers world, manuscript and research; a mode the chat moved to shows in place', () {
    expect(workModeChoices(null).map((c) => c.mode), [
      ChatWorkMode.world,
      ChatWorkMode.manuscript,
      ChatWorkMode.research,
    ]);
    expect(workModeChoices(ChatWorkMode.plot).first.mode, ChatWorkMode.plot);
    expect(workModeChoices(ChatWorkMode.chapters).map((c) => c.mode), [
      ChatWorkMode.world,
      ChatWorkMode.chapters,
      ChatWorkMode.research,
    ]);
    expect(workModeDoors().first.mode, leadWorkMode);
  });

  test('a series conversation keeps its mode, and no picker offers it otherwise', () {
    expect(ChatWorkMode.fromWire('series'), ChatWorkMode.series);
    expect(workModeChoices(ChatWorkMode.series).first.mode, ChatWorkMode.series);
    expect(workModeChoices(null).map((c) => c.mode), isNot(contains(ChatWorkMode.series)));
    final s = workModeState(kept: ChatWorkMode.series, picked: null, emptyBook: false, loading: false);
    expect((s.mode, s.needed), (ChatWorkMode.series, false));
  });

  group('workModeState', () {
    test('a conversation with no mode waits on a pick', () {
      final s = workModeState(kept: null, picked: null, emptyBook: false, loading: false);
      expect((s.mode, s.needed, s.locked), (null, true, false));
    });

    test('a pick or a kept mode is enough', () {
      expect(workModeState(kept: null, picked: ChatWorkMode.world, emptyBook: false, loading: false).needed, isFalse);
      expect(
        workModeState(kept: ChatWorkMode.research, picked: null, emptyBook: false, loading: false).mode,
        ChatWorkMode.research,
      );
    });

    test("an empty book's conversation is the server's plot, nothing to pick", () {
      final s = workModeState(kept: null, picked: null, emptyBook: true, loading: false);
      expect((s.mode, s.needed, s.locked), (ChatWorkMode.plot, false, true));
    });

    test('a conversation about a map is for the map: nothing to pick, whatever the book', () {
      final view = ChatView.fromJson({'kind': 'map', 'id': 'm1', 'title': 'The north'});
      for (final emptyBook in [false, true, null]) {
        final s = workModeState(kept: null, picked: null, emptyBook: emptyBook, loading: false, beside: view?.kind);
        expect((s.mode, s.needed, s.locked, s.unsure), (null, false, true, false));
      }
      // A page open beside a chat about the book does not make it a design.
      final board = workModeState(
        kept: null,
        picked: null,
        emptyBook: false,
        loading: false,
        beside: ChatViewKind.board,
      );
      expect(board.needed, isTrue);
    });

    test('nothing is asked while the conversation or the list is still loading', () {
      expect(workModeState(kept: null, picked: null, emptyBook: false, loading: true).needed, isFalse);
      final unknown = workModeState(kept: null, picked: null, emptyBook: null, loading: false);
      expect((unknown.needed, unknown.unsure), (false, true));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/chat/drawer_entries.dart';
import 'package:ghostkey/chat/emblems.dart';
import 'package:ghostkey/chat/search.dart';
import 'package:ghostkey/core/dates.dart';
import 'package:ghostkey/server/dto/chat.dart';

// The chat list: its blocks by age, its short times, what a search finds, and
// the drawing each chat keeps.

ChatSessionSummary _chat(String id, {DateTime? at, String? preview}) =>
    ChatSessionSummary(id: id, title: id, version: 1, updatedAt: at?.toIso8601String() ?? '', preview: preview);

void main() {
  // A Wednesday.
  final now = DateTime(2026, 12, 30, 14);

  test('blocks: today, the six days before it, then months', () {
    final entries = drawerEntries(const [], [
      _chat('a', at: DateTime(2026, 12, 30, 0, 5)),
      _chat('b', at: DateTime(2026, 12, 29, 23, 50)),
      _chat('c', at: DateTime(2026, 12, 24, 1)),
      _chat('d', at: DateTime(2026, 12, 23, 23)),
      _chat('e', at: DateTime(2025, 12, 23)),
    ], now: now);
    expect(entries.map((e) => e is DrawerHeading ? 'h:${e.label}' : (e as DrawerSession).session.id), [
      'h:Today',
      'a',
      'h:This week',
      'b',
      'c',
      'h:December',
      'd',
      'h:December 2025',
      'e',
    ]);
  });

  test('a row says its time at the resolution of its block', () {
    String time(DateTime at) => formatListTime(at.toIso8601String(), now: now);
    expect(time(DateTime(2026, 12, 30, 13, 59, 40)), 'now');
    expect(time(DateTime(2026, 12, 30, 13, 55)), '5 min');
    expect(time(DateTime(2026, 12, 30, 11, 30)), '2 h');
    expect(time(DateTime(2026, 12, 29, 23)), 'Tue');
    expect(time(DateTime(2026, 12, 12)), '12 Dec');
    expect(time(DateTime(2025, 12, 12)), '12 Dec 2025');
    expect(formatListTime('nonsense'), '');
  });

  test('a search lists the named chats, then the ones it was said in, each once', () {
    final chats = [_chat('the tower', preview: 'last words'), _chat('the letter'), _chat('tower two')];
    final found = foundChats(chats, const [
      ChatSearchHit(sessionId: 'the letter', snippet: 'by the tower'),
      ChatSearchHit(sessionId: 'the letter', snippet: 'an older tower'),
      ChatSearchHit(sessionId: 'tower two', snippet: 'a tower again'),
      ChatSearchHit(sessionId: 'gone', snippet: 'tower'),
    ], ' Tower ');
    expect(found.map((f) => (f.session.id, f.line)), [
      ('the tower', 'last words'),
      ('tower two', 'a tower again'),
      ('the letter', 'by the tower'),
    ]);
  });

  test('a chat keeps its drawing when the chat moves it to several chapters', () {
    for (final id in ['a', 'b', 'c']) {
      expect(chatEmblem(id, ChatWorkMode.chapters), chatEmblem(id, ChatWorkMode.manuscript));
    }
    // The web's copy of the table is held to the same two.
    expect(chatEmblem('ab', ChatWorkMode.world), ChatEmblem.potion);
    expect(chatEmblem('a', null), ChatEmblem.key);
  });
}

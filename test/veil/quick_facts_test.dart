import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/veil/entity_brief.dart';
import 'package:ghostkey/veil/quick_facts.dart';

BibleEntity _card(String type, {Map<String, String> gmc = const {}}) =>
    BibleEntity.fromJson({'id': 'e', 'key': 'e', 'type': type, 'name': 'E', 'gmc': gmc});

DossierGlanceItem _cell(String label, String value) => DossierGlanceItem(label: label, value: value);

EntityBrief _brief(String who, {bool unread = false}) => EntityBrief(who: who, lastSeen: null, unread: unread);

void main() {
  test("a character's quick facts are the author's answers, the dossier's where there is none", () {
    final entity = _card('character', gmc: {'External goal': 'Buy back the mill', 'Internal arc': 'Forgive'});
    final glance = [
      _cell('External goal', 'Leave town'),
      _cell('Internal goal', 'Be believed'),
      _cell('External arc', 'Stays'),
      _cell('Internal arc', 'Learns'),
    ];
    final rows = quickGmc(entity, glance);
    expect(rows.map((r) => r.question), ['Goal']);
    expect(rows.single.answers.map((a) => (a.text, a.suggested)), [
      ('Buy back the mill', false),
      ('Be believed', true),
    ]);
    expect(quickFacts(entity, glance), isEmpty);
    expect(glanceRest(entity, glance).map((c) => c.value), ['Stays', 'Forgive']);
  });

  test('a place or a term shows its first four facts, and the rest after', () {
    final entity = _card('place');
    final glance = [for (var i = 0; i < 6; i++) _cell('L$i', 'v$i')];
    expect(quickGmc(entity, glance), isEmpty);
    expect(quickFacts(entity, glance).length, 4);
    expect(glanceRest(entity, glance).map((c) => c.value), ['v4', 'v5']);
  });

  test('a stored brief shows with no model call; an unread one is read once', () async {
    final asked = <bool>[];
    Future<EntityBrief> write({required bool refresh}) async {
      asked.add(refresh);
      return _brief('Read');
    }

    final stored = EntityBriefState(read: () async => _brief('Stored'), write: write);
    await stored.open();
    expect(stored.brief!.who, 'Stored');
    expect(asked, isEmpty);

    final unread = EntityBriefState(read: () async => _brief('', unread: true), write: write);
    await unread.open();
    expect((unread.brief!.who, unread.reading), ('Read', false));
    await unread.refresh();
    expect(asked, [false, true]);
  });

  test('a page outside the story is not a failure', () async {
    Future<EntityBrief> write({required bool refresh}) async => _brief('');
    final note = EntityBriefState(read: () async => throw ServerError('not_found', 404), write: write);
    await note.open();
    expect((note.outside, note.failed), (true, false));
    final down = EntityBriefState(read: () async => throw ServerError('upstream_error', 502), write: write);
    await down.open();
    expect((down.outside, down.failed), (false, true));
  });
}

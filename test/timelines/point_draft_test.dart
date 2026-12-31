import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/story_time.dart';
import 'package:ghostkey/server/dto/timelines.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/timelines/point_draft.dart';

// The event sheet's saves, with the server's answers played by the test.

final _march = fromParts(year: 1998, month: 3, day: 14);

Map<String, dynamic> _json({String title = 'The duel', int? at, bool dated = true, List<String> also = const []}) => {
  'id': 'p1',
  'timeline_id': 'a',
  'seq': 1,
  'at': dated ? (at ?? _march) : null,
  'precision': 'day',
  'title': title,
  'notes': '',
  'weight': 1,
  'also_on': also,
};

class _Server {
  Map<String, dynamic> held = _json();
  final patches = <Map<String, dynamic>>[];
  final words = <String>[];
  Object? refuse;

  Future<TimelinePoint> update(TimelinePoint point, Map<String, dynamic> patch) async {
    patches.add(patch);
    if (refuse case final e?) throw e;
    held = {...held, ...patch};
    return TimelinePoint.fromJson(held);
  }

  Future<TimelinePoint> date(TimelinePoint point, String text) async {
    words.add(text);
    if (refuse case final e?) throw e;
    held = {...held, 'at': _march + 3 * minutesPerDay};
    return TimelinePoint.fromJson(held);
  }

  PointDraft open() => PointDraft(TimelinePoint.fromJson(held), update: update, date: date);
}

void main() {
  test('nothing changed sends nothing', () async {
    final server = _Server();
    expect(await server.open().save(withDate: true), isTrue);
    expect(server.patches, isEmpty);
    expect(server.words, isEmpty);
  });

  test('only what changed is sent, and the server\'s answer reads clean', () async {
    final server = _Server();
    final draft = server.open()..title.text = ' The wedding ';
    expect(await draft.save(), isTrue);
    expect(server.patches, [
      {'title': 'The wedding'},
    ]);
    expect(draft.title.text, 'The wedding');
    expect(draft.dirty, isFalse);
  });

  test('a half-typed date waits for its own field to be left', () async {
    final server = _Server();
    final draft = server.open()
      ..when.text = '3 da'
      ..notes.text = 'Rain.';
    await draft.save();
    expect(server.words, isEmpty);
    expect(draft.when.text, '3 da');
    draft.when.text = '3 days';
    expect(await draft.save(withDate: true), isTrue);
    expect(server.words, ['3 days']);
    expect(draft.when.text, '17 March 1998');
    expect(draft.dirty, isFalse);
  });

  test('an emptied date makes the event undated', () async {
    final server = _Server();
    final draft = server.open()..when.text = '';
    expect(await draft.save(withDate: true), isTrue);
    expect(server.patches, [
      {'at': null},
    ]);
    expect(draft.stored.at, isNull);
  });

  test('a failed save keeps what was typed, and the next one sends it', () async {
    final server = _Server()..refuse = ServerError('network_error', 0);
    final draft = server.open()
      ..title.text = 'The wedding'
      ..when.text = '2 April 1998';
    expect(await draft.save(withDate: true), isFalse);
    expect((draft.title.text, draft.when.text), ('The wedding', '2 April 1998'));
    expect(draft.error, contains("didn't save"));
    expect(draft.dirty, isTrue);
    server.refuse = null;
    expect(await draft.save(withDate: true), isTrue);
    expect(draft.error, isNull);
    expect(server.held['title'], 'The wedding');
  });

  test('words that say nothing are paid for once', () async {
    final server = _Server()..refuse = ServerError('unreadable', 422);
    final draft = server.open()..when.text = 'some day';
    expect(await draft.save(withDate: true), isFalse);
    expect(await draft.save(withDate: true), isFalse);
    expect(server.words, ['some day']);
    expect(draft.error, contains("doesn't say when"));
  });

  test('typing during a save is kept', () async {
    final server = _Server();
    final draft = server.open()..notes.text = 'Rain';
    final saving = draft.save();
    await Future<void>.microtask(() {});
    draft.notes.text = 'Rain, then snow';
    await saving;
    expect(draft.notes.text, 'Rain, then snow');
    await draft.save();
    expect(server.held['notes'], 'Rain, then snow');
  });

  test('weight and the other timelines save as they are pressed', () async {
    final server = _Server();
    final draft = server.open();
    await draft.setWeight(3);
    await draft.toggleLane('b');
    await draft.toggleLane('b');
    expect(server.patches, [
      {'weight': 3},
      {'also_on': ['b']},
      {'also_on': <String>[]},
    ]);
  });
}

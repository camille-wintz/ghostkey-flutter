import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/apparition/providers.dart' as apparition;
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/veil/duplicate_compare_screen.dart';
import 'package:ghostkey/screens/veil/duplicate_version.dart';
import 'package:ghostkey/screens/veil/entity_screen.dart';
import 'package:ghostkey/screens/veil/veil_screen.dart';
import 'package:ghostkey/server/bible/duplicates.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/button.dart';
import 'package:ghostkey/veil/duplicates.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Two cards for one thing, asked about in Veil, over a server held in memory:
// the three answers, and what a failure leaves. A phone is still the proof.

Map<String, dynamic> _card(String id, String name, {String type = 'term', Map<String, dynamic> more = const {}}) => {
  'id': id,
  'key': name.toLowerCase(),
  'type': type,
  'name': name,
  'extracted_name': name,
  'origin': 'user',
  ...more,
};

/// Names a merge or a "different" by its two ids, whichever comes first.
String _pair(String a, String b) => ([a, b]..sort()).join(':');

class _Server {
  var cards = <Map<String, dynamic>>[];

  /// The pairs that match by name, before the author has answered any.
  var twins = <(String, String)>[];
  final distinct = <String>{};
  final answers = <Map<String, dynamic>>[];
  var bibleReads = 0;
  var words = <Map<String, dynamic>>[];

  /// Answers a POST to the duplicates route before the route does.
  http.Response? Function()? refuse;

  /// The bible cannot be read from here on.
  var bibleDown = false;

  List<Map<String, String>> get open => [
    for (final (a, b) in twins)
      if (cards.any((c) => c['id'] == a) && cards.any((c) => c['id'] == b) && !distinct.contains(_pair(a, b)))
        {'a': a, 'b': b},
  ];

  Future<http.Response> answer(http.Request request) async {
    http.Response json(Object body, [int status = 200]) =>
        http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});
    final path = request.url.path;
    if (path.endsWith('/bible/duplicates')) {
      if (request.method == 'GET') return json({'pairs': open});
      if (refuse?.call() case final refused?) return refused;
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      answers.add(body);
      if (body['action'] == 'merge') {
        cards = [
          for (final c in cards)
            if (c['id'] != body['drop']) c,
        ];
      } else {
        distinct.add(_pair(body['a'] as String, body['b'] as String));
      }
      return json({'pairs': open, 'bible': null, 'spellings': <String>[]});
    }
    if (path.endsWith('/glossary')) return json({'words': words});
    if (path.endsWith('/bible')) {
      bibleReads++;
      if (bibleDown) return json({'error': 'server_error'}, 500);
      return json({
        'bible': {'series_id': 's', 'entities': cards},
        'spellings': <String>[],
      });
    }
    return json({'error': 'not_found'}, 404);
  }
}

late _Server _server;

final _long = List.generate(120, (i) => 'word$i').join(' ');

/// A pair with writing on both sides, and a third card nothing is asked about.
void _orders() => _server
  ..cards = [
    _card(
      'o1',
      'The Order',
      more: {
        'notes': '## History\n\nFounded in secret.',
        'books': [
          {
            'project_id': 'other',
            'project_name': 'Two',
            'mention_count': 3,
            'chapters': ['a', 'b', 'c'],
          },
        ],
      },
    ),
    _card(
      'o2',
      'Order',
      more: {
        'notes': _long,
        'physical_description': 'Grey cloaks.',
        'ties': [
          {'entity_id': 'm', 'relation': 'Sworn to it'},
        ],
      },
    ),
    _card('m', 'Mira', type: 'character'),
  ]
  ..twins = [('o1', 'o2')];

Future<ProviderContainer> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        projectProvider('p').overrideWith((ref) => throw UnimplementedError()),
        accessProvider.overrideWith((ref) => throw UnimplementedError()),
        quotaProvider.overrideWith((ref) => throw UnimplementedError()),
      ],
      child: MaterialApp(
        builder: (context, child) => ProjectScope(projectId: 'p', child: child!),
        home: const VeilScreen(),
      ),
    ),
  );
  await _settle(tester);
  return ProviderScope.containerOf(tester.element(find.byType(VeilScreen)));
}

/// Long enough for a call, a sheet or a push to land; a spinner never settles.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _press(WidgetTester tester, String label, {bool last = false}) async {
  final buttons = find.byWidgetPredicate((w) => w is GkButton && (w.semanticLabel ?? w.label) == label);
  final button = last ? buttons.last : buttons;
  await tester.ensureVisible(button);
  await tester.tap(button);
  await _settle(tester);
}

const _asked = 'SAME CARD TWICE?';

void main() {
  // The app keeps one client for good, made by whichever call is first.
  setUpAll(() async {
    debugServerBaseUrl = 'http://ghostkey.test';
    _server = _Server();
    await http.runWithClient(() => listDuplicateCards('p'), () => MockClient((request) => _server.answer(request)));
  });
  setUp(() => _server = _Server());

  testWidgets('keeping the first deletes the second, once its losses were named', (tester) async {
    _orders();
    final container = await _open(tester);
    expect(find.text(_asked), findsOneWidget);
    // A chapter open beside the room holds its own read of the cards.
    final beside = container.listen(apparition.bibleProvider('p'), (_, _) {});
    await _settle(tester);
    expect(beside.read().value!.entities, hasLength(3));

    await _press(tester, 'Yes, compare them');
    expect(find.byType(DuplicateVersion), findsNWidgets(2));
    // The other book's chapters count, and what is written is on the page.
    expect(find.text('In 3 chapters'), findsOneWidget);
    expect(find.text('Grey cloaks.'), findsOneWidget);
    expect(find.text('Sworn to it'), findsOneWidget);
    expect(find.textContaining('word119'), findsNothing);
    await _press(tester, 'Read all 120 words');
    expect(find.textContaining('word119', findRichText: true), findsOneWidget);

    await _press(tester, 'Keep The Order');
    expect(find.text('Keep The Order?'), findsOneWidget);
    for (final line in ['Its dossier, 120 words', 'Its description', '1 tie']) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(_server.answers, isEmpty, reason: 'nothing is written before the yes');

    // Going back is no answer.
    await _press(tester, 'Go back');
    expect(find.byType(DuplicateCompareScreen), findsOneWidget);
    expect(_server.answers, isEmpty);

    await _press(tester, 'Keep The Order');
    await _press(tester, 'Keep this one', last: true);
    expect(_server.answers, [
      {'action': 'merge', 'keep': 'o1', 'drop': 'o2'},
    ]);
    expect(find.byType(EntityScreen), findsOneWidget);
    expect(find.byType(DuplicateCompareScreen), findsNothing);
    expect(beside.read().value!.entities.map((e) => e.id), ['o1', 'm']);

    // Back in Veil, nothing is asked.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _settle(tester);
    expect(find.byType(VeilScreen), findsOneWidget);
    expect(find.text(_asked), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeping the second deletes the first', (tester) async {
    _orders();
    await _open(tester);
    await _press(tester, 'Yes, compare them');
    await _press(tester, 'Keep Order');
    expect(find.text('Its dossier, 3 words'), findsNothing, reason: 'the heading is written too');
    expect(find.textContaining('Its dossier, '), findsOneWidget);
    expect(find.text('What joins Order: its names, 3 chapters.'), findsOneWidget);
    await _press(tester, 'Keep this one', last: true);
    expect(_server.answers, [
      {'action': 'merge', 'keep': 'o2', 'drop': 'o1'},
    ]);
    expect(_server.cards.map((c) => c['id']), ['o2', 'm']);
  });

  testWidgets('"different" is not asked again, and the next pair is', (tester) async {
    _orders();
    _server
      ..cards = [..._server.cards, _card('w1', 'Wolf'), _card('w2', 'The Wolves')]
      ..twins = [('o1', 'o2'), ('w1', 'w2')];
    await _open(tester);
    expect(find.text('$_asked · 1 OF 2'), findsOneWidget);

    await _press(tester, "No, they're different");
    expect(find.text(_asked), findsOneWidget);
    expect(find.text('and The Wolves'), findsOneWidget);

    // The same answer from the comparison.
    await _press(tester, 'Yes, compare them');
    expect(find.text('Nothing written on this one yet.'), findsNWidgets(2));
    await _press(tester, "They're different after all");
    expect(find.byType(DuplicateCompareScreen), findsNothing);
    expect(find.text(_asked), findsNothing);
    expect(_server.answers.map((a) => a['action']), ['distinct', 'distinct']);
    expect(_server.cards, hasLength(5));
  });

  testWidgets('a refused answer changes nothing and can be tried again', (tester) async {
    _orders();
    await _open(tester);
    _server.refuse = () => http.Response('{"error":"server_error"}', 500);

    await _press(tester, "No, they're different");
    expect(find.text('That did not save'), findsOneWidget);
    await _press(tester, 'Got it');
    expect(find.text(_asked), findsOneWidget);

    await _press(tester, 'Yes, compare them');
    await _press(tester, 'Keep The Order');
    await _press(tester, 'Keep this one', last: true);
    expect(find.text('The server hit a problem. Try again in a moment.'), findsOneWidget);
    expect(find.text('Keep The Order?'), findsOneWidget);
    expect(_server.cards, hasLength(3));

    _server.refuse = null;
    await _press(tester, 'Keep this one', last: true);
    expect(find.byType(EntityScreen), findsOneWidget);
    expect(_server.cards, hasLength(2));
  });

  testWidgets('a card gone since is said, and the question goes with it', (tester) async {
    _orders();
    await _open(tester);
    await _press(tester, 'Yes, compare them');
    await _press(tester, 'Keep The Order');
    // Deleted on the desk in the meantime.
    _server
      ..cards = _server.cards.where((c) => c['id'] != 'o2').toList()
      ..refuse = () => http.Response('{"error":"not_found"}', 404);
    await _press(tester, 'Keep this one', last: true);
    expect(find.text('One of these cards is already gone, so nothing was changed.'), findsOneWidget);
    await _press(tester, 'Go back');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _settle(tester);
    expect(find.text(_asked), findsNothing);
  });

  testWidgets('a merge that landed is not asked about when the re-read fails', (tester) async {
    _orders();
    final container = await _open(tester);
    await _press(tester, 'Yes, compare them');
    await _press(tester, 'Keep The Order');
    _server.bibleDown = true;
    await _press(tester, 'Keep this one', last: true);
    expect(_server.answers, hasLength(1));
    expect(container.read(duplicateCardsProvider('p')), isEmpty);
  });

  testWidgets("a language's words are shown, and join the card kept", (tester) async {
    _server
      ..cards = [_card('l1', 'Old Tongue', type: 'language'), _card('l2', 'The Old Tongue', type: 'language')]
      ..twins = [('l1', 'l2')]
      ..words = [
        for (var i = 0; i < 9; i++) {'id': 'w$i', 'word': 'sael$i', 'meaning': 'water$i', 'note': '', 'sort_index': i},
      ];
    await _open(tester);
    await _press(tester, 'Yes, compare them');
    expect(find.text("The other's words, names, chapters and pictures join it. Its dossier goes."), findsOneWidget);
    expect(find.text('sael0'), findsNWidgets(2));
    expect(find.text('sael8'), findsNothing);
    await tester.tap(find.text('SHOW ALL 9 WORDS').first);
    await _settle(tester);
    expect(find.text('sael8'), findsOneWidget);
    await _press(tester, 'Keep Old Tongue');
    expect(find.text('The card The Old Tongue goes. No writing is lost with it.'), findsOneWidget);
    expect(find.text('What joins Old Tongue: its names, 9 dictionary words.'), findsOneWidget);
  });

  testWidgets('the question and the comparison fit a small phone', (tester) async {
    _orders();
    await _open(tester);
    tester.view.physicalSize = const Size(320, 560);
    await _settle(tester);
    await _press(tester, 'Yes, compare them');
    await _press(tester, 'Keep Order');
    expect(tester.takeException(), isNull);
  });

  group('writingLost', () {
    BibleEntity card(Map<String, dynamic> more) => BibleEntity.fromJson(_card('x', 'X', more: more));

    test('is empty for a card nothing is written on', () {
      expect(writingLost(card({}), ties: 0), isEmpty);
      expect(
        writingLost(
          card({
            'gmc': {'External goal': '  '},
          }),
          ties: 0,
        ),
        isEmpty,
      );
    });

    test('leaves out a language\'s words, which join the card kept', () {
      expect(whatJoins(card({}), languageWords: 1), 'names, 1 dictionary word');
      expect(whatJoins(card({}), languageWords: 0), 'names');
      expect(whatJoins(card({}), languageWords: unknownWords), 'names, dictionary words');
    });
  });

  group('dossierOpening', () {
    test('leaves a short text whole', () => expect(dossierOpening('A line.'), isNull));

    test('cuts between paragraphs, and between words where there are none', () {
      final paragraph = 'a' * 300;
      expect(dossierOpening('$paragraph\n\n$paragraph\n\n$paragraph'), paragraph);
      expect(dossierOpening(List.filled(300, 'abc').join(' ')), endsWith('abc…'));
    });
  });
}

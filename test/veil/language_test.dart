import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/quota_refusals.dart';
import 'package:ghostkey/screens/veil/language/language_screen.dart';
import 'package:ghostkey/server/bible/glossary.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/veil/language/rules_draft.dart';
import 'package:ghostkey/veil/language/word_list.dart';
import 'package:ghostkey/veil/providers.dart';
import 'package:ghostkey/ui/button.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// A language card over a server held in memory: the page, its sheets and the
// calls they make. A phone is still the proof.

typedef _Call = ({String method, String path, Map<String, dynamic>? body});

/// The routes a language card uses, holding one card and its words.
class _Server {
  final calls = <_Call>[];
  var notes = '';
  var words = <Map<String, dynamic>>[];

  /// Answers a call before the routes do.
  http.Response? Function(_Call call)? refuse;

  Map<String, dynamic> get entity => {
    'id': 'e1',
    'key': 'old tongue',
    'type': 'language',
    'name': 'Old Tongue',
    'notes': notes,
    'origin': 'user',
  };

  Map<String, dynamic> get bible => {
    'series_id': 's1',
    'entities': [entity],
  };

  Iterable<_Call> on(String method, String end) => calls.where((c) => c.method == method && c.path.endsWith(end));

  Future<http.Response> answer(http.Request request) async {
    final call = (
      method: request.method,
      path: request.url.path,
      body: request.body.isEmpty ? null : jsonDecode(request.body) as Map<String, dynamic>,
    );
    calls.add(call);
    if (refuse?.call(call) case final refused?) return refused;
    http.Response json(Object body) =>
        http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    final path = call.path;
    if (path.endsWith('/glossary/translate')) {
      return json({
        'words': [
          for (final m in call.body!['meanings'] as List) {'word': 'x$m', 'meaning': m, 'note': ''},
        ],
      });
    }
    if (path.endsWith('/glossary/rules')) return json({'rules': '## Sounds\n\nSoft vowels.'});
    if (path.endsWith('/glossary')) {
      if (call.method == 'POST') {
        for (final w in call.body!['words'] as List) {
          words = [
            ...words,
            {...(w as Map).cast<String, dynamic>(), 'id': 'w${words.length + 1}', 'sort_index': words.length},
          ];
        }
      }
      return json({'words': words});
    }
    if (path.contains('/glossary/')) {
      final id = path.split('/').last;
      if (call.method == 'DELETE') {
        words = words.where((w) => w['id'] != id).toList();
        return http.Response('', 204);
      }
      words = [for (final w in words) w['id'] == id ? {...w, ...call.body!} : w];
      return json({'word': words.firstWhere((w) => w['id'] == id)});
    }
    if (path.endsWith('/bible/entities/e1')) notes = call.body!['notes'] as String? ?? notes;
    if (path.contains('/bible')) return json({'id': 'e1', 'bible': bible, 'spellings': <String>[], ...bible});
    return http.Response('{"error":"not_found"}', 404);
  }
}

late _Server _server;

Map<String, dynamic> _word(String id, String word, String meaning) => {
  'id': id,
  'word': word,
  'meaning': meaning,
  'note': '',
  'sort_index': 0,
};

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        accessProvider.overrideWith((ref) => throw UnimplementedError()),
        quotaProvider.overrideWith((ref) => throw UnimplementedError()),
        bibleProvider('p').overrideWith((ref) async => BibleResponse.fromJson({'bible': _server.bible})),
        dossiersProvider('p').overrideWith((ref) async => const <String, Dossier>{}),
      ],
      child: MaterialApp(
        home: Consumer(
          builder: (context, ref, _) => switch (ref.watch(bibleProvider('p')).value?.entities.firstOrNull) {
            null => const SizedBox(),
            final entity => LanguageScreen(
              projectId: 'p',
              entity: entity,
              seriesId: 's1',
              deck: CardSet.mystic,
              chapters: const [],
              onInterview: () {},
              onMore: () {},
            ),
          },
        ),
      ),
    ),
  );
  await _settle(tester);
}

/// Long enough for a call, a sheet or a push to land; a spinner never settles.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// A control by the name it was given: a house button (which draws its label
/// in capitals), a line of text, or the label a screen reader hears.
Finder _control(String label) {
  final button = find.byWidgetPredicate((w) => w is GkButton && w.label == label);
  if (button.evaluate().isNotEmpty) return button;
  final text = find.text(label);
  return text.evaluate().isNotEmpty ? text : find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}(\n|\$)'));
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(_control(label).last);
  await _settle(tester);
}

Future<void> _type(WidgetTester tester, String placeholder, String text) async {
  await tester.enterText(find.widgetWithText(TextField, placeholder), text);
  await tester.pump();
}

void main() {
  // The app's one client is made on its first call, so the first call is made
  // here, inside the zone that hands it this server.
  setUpAll(() async {
    debugServerBaseUrl = 'http://ghostkey.test';
    _server = _Server();
    await http.runWithClient(() => getGlossary('p', 'e1'), () => MockClient((request) => _server.answer(request)));
  });
  setUp(() => _server = _Server());

  test('a typed list is its meanings, less bullets, blanks and repeats', () {
    expect(meaningsIn('- water\n2. friend\n\n  the old road \nwater'), ['water', 'friend', 'the old road']);
    expect(meaningsIn(' \n-\n'), isEmpty);
  });

  test('rules kept go after what the author wrote', () {
    expect(withRules('  ', '## Sounds'), '## Sounds');
    expect(withRules('Mine.\n', '## Sounds'), 'Mine.\n\n## Sounds');
  });

  testWidgets('an empty language is face-down; its first word goes in and the sheet stays up', (tester) async {
    await _open(tester);
    expect(find.text('Tap the card to turn it over'), findsOneWidget);

    await _tap(tester, 'Fill the glossary');
    await _type(tester, 'The word in Old Tongue', ' sael ');
    await _type(tester, 'What it means', 'water');
    await _tap(tester, 'Add');
    expect(_server.on('POST', '/glossary').single.body, {
      'words': [
        {'word': 'sael', 'meaning': 'water', 'note': ''},
      ],
    });
    expect(find.text('sael is in the dictionary.'), findsOneWidget);

    await _type(tester, 'What it means', 'river');
    await _tap(tester, 'Suggest');
    expect(_server.on('POST', '/translate').single.body, {
      'meanings': ['river'],
    });
    expect(find.widgetWithText(TextField, 'xriver'), findsOneWidget);
    expect(_server.words, hasLength(1), reason: 'a suggestion files nothing');
  });

  testWidgets('an edit writes only what changed, and a word is removed', (tester) async {
    _server.words = [_word('w1', 'sael', 'water'), _word('w2', 'drun', 'friend')];
    await _open(tester);
    expect(_control('Edit sael'), findsNothing, reason: 'reading changes nothing');

    await _tap(tester, 'Edit');
    await _tap(tester, 'Edit sael');
    await tester.enterText(find.widgetWithText(TextField, 'water'), 'fresh water');
    await tester.pump();
    await _tap(tester, 'Save');
    expect(_server.on('PATCH', '/glossary/w1').single.body, {'meaning': 'fresh water'});
    expect(find.text('fresh water'), findsOneWidget);

    await _tap(tester, 'Edit drun');
    await _tap(tester, 'Remove');
    expect(_server.on('DELETE', '/glossary/w2'), hasLength(1));
    expect(find.text('drun'), findsNothing);
  });

  testWidgets('rules read off the words are a draft until they are kept', (tester) async {
    _server.words = [_word('w1', 'sael', 'water')];
    await _open(tester);
    await _tap(tester, 'Edit');
    await _tap(tester, 'Deduce the rules');
    expect(find.text('The rules, as the words show them'), findsOneWidget);
    expect(_server.notes, isEmpty);

    await _tap(tester, 'Keep in the dossier');
    expect(_server.notes, '## Sounds\n\nSoft vowels.');
    expect(find.text('The rules, as the words show them'), findsNothing);
    expect(_control('Edit the rules'), findsOneWidget);
  });

  testWidgets('the rules are written by hand', (tester) async {
    await _open(tester);
    await _tap(tester, 'Describe the language');
    await tester.enterText(find.byType(TextField), 'Every noun ends in a vowel.');
    await tester.pump();
    await _tap(tester, 'Save');
    expect(_server.notes, 'Every noun ends in a vowel.');
    expect(_control('Edit the rules'), findsOneWidget);
  });

  testWidgets('a list comes back to choose from, survives leaving, and files what is ticked', (tester) async {
    _server.notes = 'Every noun ends in a vowel.';
    await _open(tester);
    await _tap(tester, 'Edit');
    await _tap(tester, 'Make a list');
    await tester.enterText(find.byType(TextField), 'water\nfriend');
    await tester.pump();
    await _tap(tester, 'Translate 2 words');
    await _tap(tester, 'Back to the card');
    await _tap(tester, 'Make a list');
    await _tap(tester, 'Keep xfriend');
    await tester.enterText(find.widgetWithText(TextField, 'xwater'), 'saela');
    await tester.pump();
    await _tap(tester, 'Add 1 word');
    expect(_server.on('POST', '/glossary').single.body, {
      'words': [
        {'word': 'saela', 'meaning': 'water', 'note': ''},
      ],
    });
    expect(find.text('saela'), findsWidgets);
  });

  testWidgets('spent credits are reported to the notice, a plan and a short glossary are said in place', (tester) async {
    _server.words = [_word('w1', 'sael', 'water')];
    final reports = <QuotaRefusalReport>[];
    final sub = quotaRefusals.listen(reports.add);
    addTearDown(sub.cancel);
    await _open(tester);
    await _tap(tester, 'Edit');

    _server.refuse = (c) => c.path.endsWith('/rules') ? http.Response('{"error":"quota_exceeded"}', 402) : null;
    await _tap(tester, 'Deduce the rules');
    expect(reports, hasLength(1));
    expect(find.textContaining('credits'), findsNothing, reason: 'the notice says it, not the page');

    _server.refuse = (c) => c.path.endsWith('/rules')
        ? http.Response('{"error":"plan_insufficient","label":"Veil","required_plan":"basic"}', 403)
        : null;
    await _tap(tester, 'Deduce the rules');
    expect(find.text('Veil is part of Basic.'), findsOneWidget);

    _server.refuse = (c) => c.path.endsWith('/rules') ? http.Response('{"error":"no_words"}', 422) : null;
    await _tap(tester, 'Deduce the rules');
    expect(find.text('Add a few more words first: three at least.'), findsOneWidget);
  });

  testWidgets('words that could not be read are not an empty language', (tester) async {
    _server.refuse = (c) => c.path.endsWith('/glossary') ? http.Response('{"error":"server_error"}', 500) : null;
    await _open(tester);
    expect(find.text('Tap the card to turn it over'), findsNothing);
    _server
      ..refuse = null
      ..words = [_word('w1', 'sael', 'water')];
    await _tap(tester, 'Try again');
    expect(find.text('sael'), findsWidgets);
  });
}

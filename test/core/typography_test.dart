// Runs `lib/core/typography/cases.json` — the one case list every copy of the
// typography answers (the server's TypeScript, the desktop's mirror of it,
// this Dart port) — and checks the table here is the server's. A case that
// fails means the Dart has drifted from the others; a new case goes in the
// server's file, then `dart run tool/typography_sync.dart`.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/locate_quote.dart';
import 'package:ghostkey/core/typography.dart';
import 'package:ghostkey/core/typography/styles.dart';
import 'package:ghostkey/core/typography/styles.g.dart';

import '../../tool/typography_sync.dart';

TypographyMode mode(Object? name) => TypographyMode.values.byName(name as String);

void main() {
  final cases = jsonDecode(File('lib/core/typography/cases.json').readAsStringSync()) as Map<String, dynamic>;
  List<Map<String, dynamic>> list(String key) => (cases[key] as List).cast<Map<String, dynamic>>();

  group('the table', () {
    test('is the server\'s, and styles.g.dart is generated from it', () => expect(typographyDrift(), isEmpty));

    test('every style is a mode the contract knows, and every mode but none has a row', () {
      final modes = {
        for (final m in TypographyMode.values)
          if (m != TypographyMode.none) m.name,
      };
      expect(styleRows.keys.toSet(), modes);
      expect(styleFor(TypographyMode.none), isNull);
      expect(defaultTypography, isNot(TypographyMode.none));
    });

    test('every style has a case', () {
      final cased = {for (final c in list('apply')) c['mode']};
      expect(cased.containsAll(styleRows.keys), isTrue);
    });
  });

  group('applyTypography', () {
    for (final c in list('apply')) {
      test('${c['mode']} · ${c['name']}', () {
        expect(applyTypography(c['text'] as String, c['before'] as String, mode(c['mode'])), c['expect']);
      });
    }
  });

  group('applySmartEdit', () {
    for (final c in list('edit')) {
      test('${c['mode']} · ${c['name']}', () {
        final edit = applySmartEdit(c['before'] as String, c['after'] as String, mode(c['mode']));
        final expected = c['expect'] as Map<String, dynamic>?;
        if (expected == null) {
          expect(edit, isNull);
        } else {
          expect(edit, isNotNull);
          expect(edit!.text, expected['text']);
          expect(edit.cursor, expected['cursor']);
        }
      });
    }
  });

  group('findUniqueQuoteRange', () {
    for (final c in list('locate')) {
      test(c['name'] as String, () {
        final range = findUniqueQuoteRange(c['doc'] as String, c['quote'] as String);
        final expected = c['expect'] as Map<String, dynamic>?;
        expect(range == null ? null : {'from': range.from, 'to': range.to}, expected);
      });
    }
  });
}

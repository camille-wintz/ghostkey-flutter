import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/veil/bible_export_sheet.dart';
import 'package:ghostkey/server/bible/api.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/veil/bible_export.dart';

void main() {
  group('bibleFileName', () {
    test("reads the server's name, accents and all", () {
      expect(
        bibleFileName(
          "attachment; filename=\"_t_.zip\"; filename*=UTF-8''%C3%89t%C3%A9%20%E2%80%94%20World%20bible.zip",
          BibleExportFormat.obsidian,
        ),
        'Été — World bible.zip',
      );
    });

    test('drops what a file name cannot carry', () {
      expect(bibleFileName("attachment; filename*=UTF-8''A%2FB%3A%20C.html", BibleExportFormat.html), 'A-B- C.html');
    });

    test('a PDF is named after the page it is made from', () {
      expect(bibleFileName("attachment; filename*=UTF-8''Vol.%202.html", BibleExportFormat.pdf), 'Vol. 2.pdf');
    });

    test('has a name when the server sent none', () {
      expect(bibleFileName(null, BibleExportFormat.html), 'World bible.html');
    });
  });

  testWidgets('the first tap makes the file, the next hands it over', (tester) async {
    final asked = <BibleExportFormat>[];
    final export = BibleExport(
      'p',
      fetch: (_, format) async {
        asked.add(format);
        return BibleFile(name: 'x.${format.extension}', bytes: Uint8List(1), format: format);
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BibleExportSheet(projectId: 'p', export: export),
        ),
      ),
    );

    expect(find.text('SHARE'), findsNothing);
    await tester.tap(find.text('EXPORT'));
    await tester.pumpAndSettle();
    expect(find.text('SHARE'), findsOneWidget);
    expect(find.text('DOWNLOAD'), findsOneWidget);

    // Another format is another file, and one already made is not made twice.
    await tester.tap(find.text('As a web page'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EXPORT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('For Obsidian'));
    await tester.pumpAndSettle();
    expect(find.text('SHARE'), findsOneWidget);
    expect(asked, [BibleExportFormat.obsidian, BibleExportFormat.html]);
  });

  testWidgets('an empty bible says so', (tester) async {
    final export = BibleExport('p', fetch: (_, _) => throw ServerError('empty_bible', 409));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BibleExportSheet(projectId: 'p', export: export),
        ),
      ),
    );
    await tester.tap(find.text('EXPORT'));
    await tester.pumpAndSettle();
    expect(find.text('There are no cards to export yet.'), findsOneWidget);
  });
}

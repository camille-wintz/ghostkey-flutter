import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/offline/mirror.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/wisp/starter_chapter.dart';
import 'package:ghostkey/screens/wisp/wisp_room.dart';
import 'package:ghostkey/server/client.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/wisp/access.dart';
import 'package:ghostkey/wisp/critique.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Wisp over a book with nothing written in it: the manuscript is uploaded
// from the room, into this book, and the room becomes itself.

base class _File extends PlatformFile {
  @override
  String get name => 'Vell.docx';
  @override
  Future<int> length() async => 12;
  @override
  Future<Uint8List> readAsBytes() async => Uint8List(12);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Picker extends FilePickerPlatform {
  PlatformFile? file;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => file;
}

Map<String, dynamic> _chapter(String id, int words) => {
  'type': 'chapter',
  'id': id,
  'kind': 'chapter',
  'filename': '$id.md',
  'version': 1,
  'word_count': words,
  'updated_at': '',
};

ProjectFull _book(List<Map<String, dynamic>> chapters) => ProjectFull.fromJson(_bookJson(chapters));

Map<String, dynamic> _bookJson(List<Map<String, dynamic>> chapters) => {
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': chapters,
  'notes': <Object>[],
  'assets': <Object>[],
};

void main() {
  final picker = _Picker();
  final uploads = <Uri>[];
  final calls = <String>[];
  // The book as the server holds it, for a read past the provider.
  var held = <Map<String, dynamic>>[];
  var status = 'running';
  Map<String, dynamic>? refusal;
  var book = _book([]);

  http.Response json(Object body, [int code = 200]) =>
      http.Response(jsonEncode(body), code, headers: {'content-type': 'application/json; charset=utf-8'});

  http.Response answer(http.Request request) {
    final path = request.url.path;
    calls.add('${request.method} $path');
    if (request.method == 'GET' && path == '/api/projects/p') return json(_bookJson(held));
    if (request.method == 'DELETE' || path.contains('/drafts/')) return json({'ok': true, 'draft': <String, Object>{}});
    if (path.endsWith('/restore')) {
      return json({
        'document': {'id': 'Chapter 1'},
      });
    }
    final job = {'id': 'j1', 'kind': 'manuscript_import', 'project_id': 'p', 'label': 'Import', 'status': status};
    if (path.endsWith('/import-manuscript')) {
      uploads.add(request.url);
      if (refusal != null) return json(refusal!, 400);
      return json({
        'job': job,
        'project': {'id': 'p', 'name': 'Book'},
      }, 202);
    }
    if (path.endsWith('/jobs/j1')) return json({'job': job});
    if (path.endsWith('/jobs')) return json({'jobs': <Object>[]});
    return json({'error': 'not_found'}, 404);
  }

  setUpAll(() {
    debugServerBaseUrl = 'http://stand-in';
    FilePickerPlatform.instance = picker;
    return http.runWithClient(() async {
      await apiFetch('/warm', auth: false).then((_) {}, onError: (_) {});
    }, () => MockClient((request) async => answer(request)));
  });
  tearDownAll(() => debugServerBaseUrl = null);

  setUp(() {
    picker.file = _File();
    uploads.clear();
    calls.clear();
    held = [_chapter('Chapter 1', 0)];
    status = 'running';
    refusal = null;
    // What a book started on the phone holds before a word is typed.
    book = _book([_chapter('Chapter 1', 0)]);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openWisp(WidgetTester tester) async {
    // No folder to keep files in, so no offline copy and no journal: the disk
    // only moves in real time.
    mirror.debugNewLine();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => null,
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          projectProvider('p').overrideWith((ref) async => book),
          accessProvider.overrideWith((ref) async => const AccessSnapshot(plan: Plan.pro, capabilities: [])),
        ],
        child: const MaterialApp(
          home: ProjectScope(projectId: 'p', child: WispRoom()),
        ),
      ),
    );
    await settle(tester);
  }

  final upload = find.text('UPLOAD MANUSCRIPT');
  const deleted = 'DELETE /api/projects/p/documents/Chapter%201';
  const restored = 'POST /api/projects/p/documents/Chapter%201/restore';

  testWidgets('the manuscript goes into this book, and the critique takes the card', (tester) async {
    await openWisp(tester);
    expect(upload, findsOneWidget);
    expect(find.text('Or have the whole book read'), findsNothing);

    await tester.tap(upload);
    await settle(tester);
    final removed = calls.indexOf(deleted);
    expect(removed, isNonNegative);
    expect(removed, lessThan(calls.indexOf('POST /api/projects/p/import-manuscript')));
    expect(uploads.single.path, '/api/projects/p/import-manuscript');
    expect(uploads.single.queryParameters, {'name': 'Vell.docx'});
    expect(upload, findsNothing);

    status = 'done';
    book = _book([_chapter('The Gate', 1200)]);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text('Bring your manuscript'), findsNothing);
    expect(find.text('Or have the whole book read'), findsOneWidget);
    expect(calls, isNot(contains(restored)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing the picker says nothing', (tester) async {
    picker.file = null;
    await openWisp(tester);
    await tester.tap(upload);
    await settle(tester);
    expect(uploads, isEmpty);
    expect(calls, isNot(contains(deleted)));
    expect(upload, findsOneWidget);
  });

  testWidgets('a file that cannot be read says why, and can be tried again', (tester) async {
    refusal = {'error': 'unsupported_format'};
    await openWisp(tester);
    await tester.tap(upload);
    await settle(tester);
    expect(find.textContaining('That is not a manuscript this can read'), findsOneWidget);
    expect(calls, containsAllInOrder([deleted, restored]));
    expect(upload, findsOneWidget);
  });

  testWidgets('an import that fails on the server puts the blank chapter back', (tester) async {
    await openWisp(tester);
    await tester.tap(upload);
    await settle(tester);
    expect(calls, isNot(contains(restored)));
    status = 'error';
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(calls, contains(restored));
    expect(upload, findsOneWidget);
  });

  testWidgets('a chapter written since on another device is left alone', (tester) async {
    held = [_chapter('Chapter 1', 40)];
    await openWisp(tester);
    await tester.tap(upload);
    await settle(tester);
    expect(uploads, hasLength(1));
    expect(calls, isNot(contains(deleted)));
    status = 'done';
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
  });

  test('the starter is only the lone, unnamed, never saved first chapter', () {
    final blank = _chapter('Chapter 1', 0);
    expect(untouchedStarter(_book([blank]))?.id, 'Chapter 1');
    expect(untouchedStarter(_book([])), isNull);
    expect(untouchedStarter(_book([_chapter('The Gate', 0)])), isNull);
    expect(untouchedStarter(_book([blank, _chapter('Chapter 2', 0)])), isNull);
    expect(untouchedStarter(_book([{...blank, 'version': 2}])), isNull);
  });

  test('empty is no words, and never an unknown count', () {
    expect(bookIsEmpty(null), isFalse);
    expect(bookIsEmpty(_book([])), isTrue);
    expect(bookIsEmpty(_book([_chapter('a', 0)])), isTrue);
    expect(bookIsEmpty(_book([_chapter('a', 3)])), isFalse);
  });

  test('a critique opens past a blank chapter', () {
    final chapters = critiqueChapters(_book([_chapter('a', 0), _chapter('b', 900)]).chapters);
    expect(openingChapter(chapters, 'a.md')?.id, 'b');
  });
}

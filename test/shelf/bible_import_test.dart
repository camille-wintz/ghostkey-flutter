import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/shelf/empty_shelf_card.dart';
import 'package:ghostkey/screens/shelf/new_novel_sheet.dart';
import 'package:ghostkey/screens/veil/veil_screen.dart';
import 'package:ghostkey/server/client.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/store/active_project.dart';
import 'package:ghostkey/veil/providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// A book started from the author's own world bible, from the shelf's door to
// the open book, over a stand-in server and a picker that answers at once.

base class _File extends PlatformFile {
  _File(this.name, {int? size}) : size = size ?? 12;
  @override
  final String name;
  final int size;

  @override
  Future<int> length() async => size;
  @override
  Future<Uint8List> readAsBytes() async => Uint8List(size);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Picker extends FilePickerPlatform {
  PlatformFile? file;
  List<String>? offered;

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
  }) async {
    offered = allowedExtensions;
    return file;
  }
}

class _Server {
  final calls = <String>[];
  Map<String, dynamic>? created;
  Uri? upload;

  /// Answers the import itself with a refusal.
  Map<String, dynamic>? refusal;

  /// What the job says each time it is asked after; the last one repeats.
  List<Map<String, dynamic>> job = [_job(fraction: 0)];
  List<String> cards = [];

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

  Map<String, dynamic> _step() => job.length > 1 ? job.removeAt(0) : job.first;

  http.Response answer(http.Request request) {
    final path = request.url.path;
    calls.add('${request.method} $path');
    if (request.method == 'POST' && path == '/api/projects') {
      created = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({
        'project': {'id': 'new', 'name': created!['name'], 'title': created!['title']},
      }, 201);
    }
    if (path.endsWith('/import-bible') || path.endsWith('/import-manuscript')) {
      upload = request.url;
      if (refusal != null) return _json(refusal!, 400);
      return _json({
        'job': _step(),
        'project': {'id': 'new', 'name': 'n'},
      }, 202);
    }
    if (path.endsWith('/jobs/j1')) return _json({'job': _step()});
    if (path.endsWith('/jobs')) return _json({'jobs': [_step()]});
    if (path.endsWith('/bible')) return _json(_bible(cards));
    if (request.method == 'DELETE') return _json({'ok': true});
    return _json({'error': 'not_found'}, 404);
  }

  bool get deleted => calls.contains('DELETE /api/projects/new');
  bool get made => calls.contains('POST /api/projects');
}

Map<String, dynamic> _job({String status = 'running', double fraction = 0, String? detail}) => {
  'id': 'j1',
  'kind': 'bible_import',
  'project_id': 'new',
  'label': 'Import a world bible',
  'status': status,
  'progress': {
    'label': fraction > 0.5 ? 'Filing 60 entries' : 'Reading the bible',
    'current': fraction > 0.5 ? 25 : 0,
    'total': 60,
    'fraction': fraction,
    'indeterminate': fraction == 0,
  },
  'error': status == 'error' ? 'failed' : null,
  'error_detail': detail,
};

Map<String, dynamic> _bible(List<String> names) => {
  'bible': {
    'series_id': 's',
    'entities': [
      for (final name in names)
        {
          'id': 'id-$name',
          'key': name.toLowerCase(),
          'type': 'character',
          'name': name,
          'extracted_name': name,
          'origin': 'user',
        },
    ],
  },
};

void main() {
  var server = _Server();
  final picker = _Picker();
  late ProviderContainer container;

  // The app's one client is made on its first call, so it is made here.
  setUpAll(() {
    debugServerBaseUrl = 'http://stand-in';
    FilePickerPlatform.instance = picker;
    return http.runWithClient(() async {
      await apiFetch('/warm', auth: false).then((_) {}, onError: (_) {});
    }, () => MockClient((request) async => server.answer(request)));
  });
  tearDownAll(() => debugServerBaseUrl = null);

  setUp(() {
    server = _Server();
    picker.file = _File('Notes on Vell.docx');
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// The empty shelf, through the bible's door, to its step of the sheet.
  Future<void> openDoor(WidgetTester tester, {String door = 'Import my world bible'}) async {
    phone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accessProvider.overrideWith((ref) => throw UnimplementedError())],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                container = ProviderScope.containerOf(context);
                return EmptyShelfCard(onPick: (step) => showNewNovelSheet(context, step: step));
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(door));
    await settle(tester);
  }

  Future<void> import(WidgetTester tester, {String title = 'Vell'}) async {
    await openDoor(tester);
    await tester.enterText(find.byType(TextField), title);
    await tester.pump();
    await tester.tap(find.text('IMPORT WORLD BIBLE'));
    await settle(tester);
  }

  String? opened() => container.read(activeProjectProvider).projectId;

  testWidgets('the book opens once its first cards are filed, with the rest still coming', (tester) async {
    server.job = [_job(), _job(), _job(fraction: 0.7)];
    await import(tester);
    expect(server.created, {'name': 'Vell', 'title': 'Vell'});
    expect(server.upload!.queryParameters, {'name': 'Notes on Vell.docx'});
    expect(picker.offered, ['docx', 'pdf', 'md', 'txt', 'csv', 'tsv', 'xlsx', 'json', 'zip']);
    expect(find.text('Reading the bible'), findsOneWidget);
    expect(opened(), isNull);

    await tester.pump(const Duration(seconds: 2));
    expect(opened(), isNull);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(opened(), 'new');
    expect(server.deleted, isFalse);
  });

  testWidgets('no title, no import', (tester) async {
    await openDoor(tester);
    await tester.tap(find.text('IMPORT WORLD BIBLE'));
    await settle(tester);
    expect(server.made, isFalse);
  });

  testWidgets('a file the server refuses leaves no book, and says why', (tester) async {
    server.refusal = {'error': 'no_sections'};
    await import(tester);
    expect(find.textContaining('has no headings to read entries from'), findsOneWidget);
    expect(server.deleted, isTrue);
    expect(opened(), isNull);
    // The title is still there to try another file under.
    expect(find.text('Vell'), findsOneWidget);
  });

  testWidgets('a run that fails before it files anything leaves no book', (tester) async {
    server.job = [_job(), _job(status: 'error', detail: 'The reader stopped.')];
    await import(tester);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text('The reader stopped.'), findsOneWidget);
    expect(server.deleted, isTrue);
    expect(opened(), isNull);
  });

  testWidgets('a run that fails after filing cards keeps the book that holds them', (tester) async {
    server
      ..job = [_job(), _job(status: 'error', detail: 'The reader stopped.')]
      ..cards = ['Ada'];
    await import(tester);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.textContaining('is in the new book'), findsOneWidget);
    expect(server.deleted, isFalse);
  });

  testWidgets('a file that is no bible goes to the chat, in the book kept for it', (tester) async {
    server.refusal = {
      'error': 'no_entities',
      'chat_handoff': {'item_id': 'i1', 'title': 'Notes on Vell', 'project_id': 'new'},
    };
    await import(tester);
    expect(find.text('Nothing in that file read as a world bible entry.'), findsOneWidget);
    expect(server.deleted, isFalse);

    await tester.tap(find.text('IMPORT IT WITH THE CHAT'));
    await settle(tester);
    expect(opened(), 'new');
    expect(container.read(activeProjectProvider).chatLanding, (itemId: 'i1', title: 'Notes on Vell'));
  });

  testWidgets('a file the phone can turn away never makes a book', (tester) async {
    picker.file = _File('Vell.epub');
    await import(tester);
    expect(find.textContaining('A world bible can come in as'), findsOneWidget);

    picker.file = _File('Vell.pdf', size: 21 * 1024 * 1024);
    await tester.tap(find.text('IMPORT WORLD BIBLE'));
    await settle(tester);
    expect(find.textContaining('takes up to 20 MB'), findsOneWidget);

    picker.file = null;
    await tester.tap(find.text('IMPORT WORLD BIBLE'));
    await settle(tester);
    expect(find.textContaining('MB'), findsNothing);
    expect(server.made, isFalse);
  });

  testWidgets('a manuscript still comes in, named after its file', (tester) async {
    server.job = [_job(), _job(status: 'done', fraction: 1)];
    await openDoor(tester, door: 'Import my manuscript');
    await tester.tap(find.text('IMPORT MANUSCRIPT'));
    await settle(tester);
    expect(server.created!['title'], 'Notes on Vell');
    expect(opened(), isNull);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(opened(), 'new');
  });

  testWidgets('Veil shows the import going, and its cards as they land', (tester) async {
    phone(tester);
    server.cards = ['Ada'];
    server.job = [_job(fraction: 0.7), _job(fraction: 0.7), _job(status: 'done', fraction: 1)];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectProvider('new').overrideWith((ref) => throw UnimplementedError()),
          dossiersProvider('new').overrideWith((ref) async => const <String, Dossier>{}),
          accessProvider.overrideWith((ref) => throw UnimplementedError()),
        ],
        child: MaterialApp(
          builder: (context, child) => ProjectScope(projectId: 'new', child: child!),
          home: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return const VeilScreen();
            },
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Filing 60 entries — 25 of 60'), findsOneWidget);

    int held() => container.read(bibleProvider('new')).value!.entities.length;
    expect(held(), 1);
    server.cards = ['Ada', 'Bram', 'Cade'];
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(held(), 3);
    expect(find.textContaining('Filing 60 entries'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

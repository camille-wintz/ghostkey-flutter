import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/account/connector/assistants.dart';
import 'package:ghostkey/screens/account/connector/connect_sheet.dart';
import 'package:ghostkey/screens/account/connector/connector_section.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/connector.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/button.dart';

const _url = 'https://api.example.com/api/mcp';

final _claude = Connection.fromJson({
  'client_id': 'gk_1',
  'name': 'Claude',
  'connected_at': '2026-12-12T12:00:00Z',
  'last_used_at': '2026-12-29T12:00:00Z',
});

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && w.label == label);

Future<void> _show(
  WidgetTester tester, {
  required List<Connection> Function() connected,
  Future<void> Function(String)? disconnect,
  bool canConnect = true,
  bool granted = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        connectionsProvider.overrideWith((ref) async => connected()),
        accessProvider.overrideWith(
          (ref) async => AccessSnapshot.fromJson({
            'plan': 'free',
            'capabilities': [
              {'id': 'connector.mcp', 'label': 'Connected apps', 'granted': granted, 'required_plan': 'basic'},
            ],
          }),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ConnectorSection(canConnect: canConnect, disconnect: disconnect ?? (_) async {}),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists what is connected and since when', (tester) async {
    await _show(tester, connected: () => [_claude]);
    expect(find.text('Claude'), findsOneWidget);
    expect(find.text('Connected 12 December 2026 · last used 29 December 2026'), findsOneWidget);
    expect(_button('Connect another app'), findsOneWidget);
  });

  testWidgets('disconnects only after a yes, and the row goes', (tester) async {
    final connected = [_claude];
    final cut = <String>[];
    await _show(
      tester,
      connected: () => [...connected],
      disconnect: (id) async {
        cut.add(id);
        connected.clear();
      },
    );

    await tester.tap(_button('Disconnect'));
    await tester.pumpAndSettle();
    expect(find.text('Disconnect Claude?'), findsOneWidget);
    await tester.tap(_button('Cancel'));
    await tester.pumpAndSettle();
    expect(cut, isEmpty);
    expect(find.text('Claude'), findsOneWidget);

    await tester.tap(_button('Disconnect'));
    await tester.pumpAndSettle();
    await tester.tap(_button('Disconnect').last);
    await tester.pumpAndSettle();
    expect(cut, ['gk_1']);
    expect(find.text('Claude'), findsNothing);
    expect(_button('Connect an app'), findsOneWidget);
  });

  testWidgets('a disconnect that fails says so and keeps the row', (tester) async {
    await _show(tester, connected: () => [_claude], disconnect: (_) async => throw ServerError('network_error', 0));
    await tester.tap(_button('Disconnect'));
    await tester.pumpAndSettle();
    await tester.tap(_button('Disconnect').last);
    await tester.pumpAndSettle();
    expect(find.text('Claude is still connected'), findsOneWidget);
    await tester.tap(_button('OK'));
    await tester.pumpAndSettle();
    expect(_button('Disconnect'), findsOneWidget);
  });

  testWidgets('a plan without it says which one has it', (tester) async {
    await _show(tester, connected: () => [], granted: false);
    await tester.tap(_button('Connect an app'));
    await tester.pumpAndSettle();
    expect(find.text('Connected apps is part of Basic'), findsOneWidget);
  });

  testWidgets('a suspended account can cut an app and add none', (tester) async {
    await _show(tester, connected: () => [_claude], canConnect: false);
    expect(_button('Disconnect'), findsOneWidget);
    expect(_button('Connect another app'), findsNothing);
  });

  testWidgets('the sheet copies the address', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showConnectSheet(context, url: _url),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text(_url), findsOneWidget);
    await tester.tap(_button('Copy the address'));
    await tester.pump();
    expect(copied, _url);
    expect(_button('Copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(_button('Copy the address'), findsOneWidget);
  });

  test("Claude's link carries the name and the address", () {
    final door = assistants.first.door(_url);
    expect(door.host, 'claude.ai');
    expect(door.path, '/customize/connectors');
    expect(door.queryParameters['connectorName'], 'Ghostkey');
    expect(door.queryParameters['connectorUrl'], _url);
  });
}

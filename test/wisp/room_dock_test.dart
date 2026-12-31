import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/wisp/wisp_room.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/dock/room_dock.dart';

// Wisp under the rooms' shared dock: its four tabs, no plus, and the last
// report clear of the dock once scrolled to.

final _project = ProjectFull.fromJson({
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': <Object>[],
  'notes': <Object>[],
  'assets': <Object>[],
});

void main() {
  testWidgets('each tab opens from the dock, and the reports end above it', (tester) async {
    tester.view.physicalSize = const Size(360, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          projectProvider('p').overrideWith((ref) async => _project),
          accessProvider.overrideWith((ref) async => const AccessSnapshot(plan: Plan.pro, capabilities: [])),
        ],
        child: const MaterialApp(
          home: ProjectScope(projectId: 'p', child: WispRoom()),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Finder door(String label) => find.descendant(of: find.byType(RoomDock), matching: find.text(label));
    await settle();
    for (final label in ['Chapters', 'Outline', 'Dev edit', 'Reports']) {
      await tester.tap(door(label));
      await settle();
      expect(tester.takeException(), isNull);
    }
    expect(find.bySemanticsLabel('Add to the book'), findsNothing);

    await tester.drag(find.text('What the light turned up.'), const Offset(0, -2000));
    await settle();
    expect(
      tester.getBottomLeft(find.text('Genre expectations')).dy,
      lessThan(tester.getTopLeft(find.byType(RoomDock)).dy),
    );
  });
}

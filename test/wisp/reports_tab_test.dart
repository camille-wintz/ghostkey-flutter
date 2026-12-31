import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/wisp/critique/report_row.dart';
import 'package:ghostkey/screens/wisp/critique/reports_tab.dart';
import 'package:ghostkey/server/dto/jobs.dart';
import 'package:ghostkey/wisp/pages.dart';
import 'package:ghostkey/wisp/providers.dart';

// Wisp's Reports tab: every report a row in its order, the one being written
// saying how far it is, and plot holes saying what it waits on.

JobSnapshot _job(String kind, {String? subject, List<Object> questions = const [], String status = 'running'}) =>
    JobSnapshot.fromJson({
      'id': kind,
      'kind': kind,
      'project_id': 'p',
      'status': status,
      'subject': subject,
      'questions': questions,
      'progress': {
        'label': 'Reading chapter 13, the harbour fire',
        'current': 12,
        'total': 24,
        'fraction': 0.5,
        'indeterminate': false,
      },
    });

void main() {
  testWidgets('each report is a row, saying what goes on in it', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final jobs = [
      _job('book_analysis', subject: 'theme'),
      _job('continuity', status: 'done', questions: [
        {'id': 'q', 'question': 'Which is it?', 'options': <Object>[]},
      ]),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [wispJobsProvider('p').overrideWith((ref) async => jobs)],
        child: const MaterialApp(
          home: Scaffold(
            body: ProjectScope(projectId: 'p', child: ReportsTab()),
          ),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final rows = tester.widgetList<ReportRow>(find.byType(ReportRow));
    expect([for (final row in rows) row.page], reportPages);
    expect([for (final row in rows) if (row.running) row.page], [WispPage.theme]);
    expect(find.text('12 of 24'), findsOneWidget);
    expect(find.text('Reading chapter 13, the harbour fire'), findsOneWidget);
    expect(find.text('1 question waiting'), findsOneWidget);
    expect(find.text(WispPage.pacing.description), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

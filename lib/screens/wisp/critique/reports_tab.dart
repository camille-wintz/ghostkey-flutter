import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ds/tokens.dart';
import '../../../wisp/pages.dart';
import '../../../wisp/providers.dart';
import '../../project/project_root.dart';
import '../wisp_page_screen.dart';
import 'report_row.dart';
import 'reports_head.dart';

/// The book's reports, each a page pushed over the room: line editing, plot
/// holes, pacing, theme, genre expectations.
class ReportsTab extends ConsumerWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final running = ref.watch(wispRunningTasksProvider(projectId));
    final questions = ref.watch(continuityQuestionsProvider(projectId)).length;

    Future<void> open(WispPage page) async {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WispPageScreen(page: page)));
      // A run started on the page is on the feed by now.
      if (context.mounted) ref.invalidate(wispJobsProvider(projectId));
    }

    return RefreshIndicator(
      color: Ds.accent,
      backgroundColor: Ds.panel,
      onRefresh: () => ref.refresh(wispJobsProvider(projectId).future),
      child: ListView(
        padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          const ReportsHead(),
          const SizedBox(height: 12),
          for (final page in reportPages)
            ReportRow(
              page: page,
              running: running.containsKey(page),
              progress: running[page],
              status: page == WispPage.continuity && questions > 0
                  ? '$questions ${questions == 1 ? 'question' : 'questions'} waiting'
                  : null,
              onPressed: () => open(page),
            ),
        ],
      ),
    );
  }
}

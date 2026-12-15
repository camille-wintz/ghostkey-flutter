import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ds/tokens.dart';
import '../../../ui/page_row.dart';
import '../../../wisp/pages.dart';
import '../../../wisp/providers.dart';
import '../../project/project_root.dart';
import '../wisp_page_screen.dart';
import 'tab_head.dart';

/// The book's reports, each a page pushed over the room: line editing, plot
/// holes, pacing, theme, genre expectations.
class ReportsTab extends ConsumerWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final running = ref.watch(wispRunningTasksProvider(projectId));
    final questions = ref.watch(continuityQuestionsProvider(projectId)).length;

    void open(WispPage page) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WispPageScreen(page: page)));

    return RefreshIndicator(
      color: Ds.accent,
      backgroundColor: Ds.panel,
      onRefresh: () => ref.refresh(wispJobsProvider(projectId).future),
      child: ListView(
        padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          const TabHead(
            eyebrow: 'Wisp · Reports',
            title: 'What the book carries',
            line: 'Each one reads the whole book and keeps its report here.',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                for (final page in reportPages)
                  PageRow(
                    icon: page.icon,
                    label: page.label,
                    description: page.description,
                    descriptionLines: 2,
                    status: switch (page) {
                      WispPage.continuity when questions > 0 =>
                        '$questions ${questions == 1 ? 'question' : 'questions'} waiting',
                      _ when running.contains(page) => 'Running…',
                      _ => null,
                    },
                    onOpen: () => open(page),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

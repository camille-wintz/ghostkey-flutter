import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ds/tokens.dart';
import '../../../server/errors.dart';
import '../../../server/providers.dart';
import '../../../ui/page_notice.dart';
import '../../../ui/room_subtitle.dart';
import '../../../ui/room_title_bar.dart';
import '../../../wisp/providers.dart';
import '../../project/project_root.dart';
import '../wisp_page_loading.dart';
import 'critique_report.dart';

/// A critique read in full, pushed over the room: its name in the bar, the
/// book under it.
class CritiqueReportScreen extends ConsumerWidget {
  const CritiqueReportScreen({super.key, required this.critique, required this.title});
  final CritiqueKey critique;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookTitle = ref.watch(projectProvider(ProjectScope.of(context))).value?.project.displayTitle;
    final read = ref.watch(critiqueProvider(critique));
    final Widget body = switch (read) {
      AsyncValue(:final value?) when value.report != null => CritiqueReport(read: value),
      AsyncValue(:final error?) when !read.hasValue => PageNotice("The critique wouldn't load: ${messageFor(error)}", error: true),
      AsyncValue(hasValue: true) => const PageNotice('There is no critique here yet.'),
      _ => const WispPageLoading('Opening the critique…'),
    };
    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RoomTitleBar(
              title: title,
              subtitle: bookTitle == null ? null : RoomSubtitle(bookTitle),
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: RefreshIndicator(
                color: Ds.accent,
                backgroundColor: Ds.panel,
                onRefresh: () => ref.refresh(critiqueProvider(critique).future),
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 48), children: [body]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

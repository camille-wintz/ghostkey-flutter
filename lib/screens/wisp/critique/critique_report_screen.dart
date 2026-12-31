import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../access/capability.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/wisp.dart';
import '../../../server/errors.dart';
import '../../../server/providers.dart';
import '../../../ui/lock_notice.dart';
import '../../../ui/page_notice.dart';
import '../../../ui/room_subtitle.dart';
import '../../../ui/room_title_bar.dart';
import '../../../wisp/access.dart';
import '../../../wisp/comments_docx.dart';
import '../../../wisp/critique.dart';
import '../../../wisp/providers.dart';
import '../../../wisp/report_markdown.dart';
import '../../../wisp/report_names.dart';
import '../../../wisp/report_pdf.dart';
import '../report_tools.dart';
import '../wisp_page_loading.dart';
import 'critique_report.dart';
import 'margin/margin_door.dart';
import 'margin/margin_reader_screen.dart';

/// A critique read in full, pushed over the room: its name in the bar, the
/// book under it, then the ways to keep it and the door to its margin notes
/// before the report itself.
class CritiqueReportScreen extends ConsumerWidget {
  const CritiqueReportScreen({super.key, required this.critique, required this.title});
  final CritiqueKey critique;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(projectProvider(critique.projectId)).value;
    final bookTitle = project?.project.displayTitle;
    final fullGate = ref.watch(capabilityProvider(fullReportsCapability));
    final read = ref.watch(critiqueProvider(critique));
    final name = critiqueName(critique.analysis, critiqueChapters(project?.chapters ?? const []), critique.chapter);

    Widget tools(AnalysisReport report) {
      final text = critiqueMarkdown(report);
      final book = bookTitle ?? 'Book';
      return ReportTools(
        projectId: critique.projectId,
        noteName: name,
        noteText: text,
        pdf: () => ReportPdf(bookTitle: book, name: name, markdown: text),
        onLocked: fullGate.granted ? null : () => explainLock(context, fullGate, fullReportsLabel),
        word: report.marginNotes.isEmpty ? null : () => shareCommentsDocx(critique, name: '$book — $name'),
      );
    }

    final Widget body = switch (read) {
      AsyncValue(:final value?) when value.report != null => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          tools(value.report!),
          if (value.report!.marginNotes.isNotEmpty) ...[
            MarginDoor(
              wholeBook: critique.chapter == null,
              count: value.report!.marginNotes.length,
              onOpen: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => MarginReaderScreen(critique: critique)),
              ),
            ),
            const SizedBox(height: 28),
          ],
          CritiqueReport(read: value),
        ],
      ),
      AsyncValue(:final error?) when !read.hasValue => PageNotice(
        "The critique wouldn't load: ${messageFor(error)}",
        error: true,
      ),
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

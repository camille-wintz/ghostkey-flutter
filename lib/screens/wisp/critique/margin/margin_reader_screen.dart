import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../access/capability.dart';
import '../../../../ds/tokens.dart';
import '../../../../server/errors.dart';
import '../../../../ui/lock_notice.dart';
import '../../../../ui/page_notice.dart';
import '../../../../ui/room_title_bar.dart';
import '../../../../wisp/access.dart';
import '../../../../wisp/providers.dart';
import '../../wisp_page_loading.dart';
import 'margin_reader.dart';

/// The pages a critique read, pushed over it: the desk's book with the
/// editor's notes, with the notes under the page instead of beside it.
class MarginReaderScreen extends ConsumerWidget {
  const MarginReaderScreen({super.key, required this.critique});
  final CritiqueKey critique;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final read = ref.watch(critiquePagesProvider(critique));
    final fullGate = ref.watch(capabilityProvider(fullReportsCapability));
    Widget said(Widget child) => ListView(padding: const EdgeInsets.all(20), children: [child]);

    final Widget body = switch (read) {
      AsyncValue(:final value?) => switch (value.book) {
        null => said(const PageNotice('There is no critique here yet.')),
        final book when book.pages.isEmpty => said(
          const PageNotice('The chapters the editor read are no longer in the book.'),
        ),
        final book => MarginReader(
          book: book,
          hidden: value.hiddenNotes,
          onReadAll: () => explainLock(context, fullGate, fullReportsLabel),
        ),
      },
      AsyncValue(:final error?) => said(PageNotice("The pages wouldn't open: ${messageFor(error)}", error: true)),
      _ => said(const WispPageLoading('Opening the book…')),
    };
    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RoomTitleBar(
              title: 'In the margin',
              backLabel: 'Back to the critique',
              line: false,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

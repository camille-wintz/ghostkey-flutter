import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/quota_refusals.dart';
import '../../chat/arrival.dart';
import '../../chat/providers.dart';
import '../../chat/quota_feature.dart';
import '../../mara/open_board.dart';
import '../../mara/pages.dart';
import '../../mara/plots.dart';
import '../../mara/providers.dart';
import '../../mara/series_plot.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/plots.dart';
import '../../server/errors.dart';
import '../../server/plots/api.dart';
import '../../server/providers.dart';
import '../../ui/lock_notice.dart';
import '../../ui/notice_modal.dart';
import '../phantom/phantom_screen.dart';
import '../project/project_root.dart';
import 'mara_page_screen.dart';
import 'outline/outline_page.dart';

/// Where a plot opens: an outline its page, a board Cards on that board, a
/// conversation the chat — with [ask] sent as the author's first message.
Future<void> openPlot(BuildContext context, WidgetRef ref, Plot plot, {String? ask}) async {
  final projectId = ProjectScope.of(context);
  if (plot.mode == PlotMode.cards && plot.storyMapId != null) {
    ref.read(openBoardProvider(projectId).notifier).open(plot.storyMapId!);
    await openMaraPage(context, MaraPage.cards);
  } else if (plot.mode == PlotMode.chat && plot.sessionId != null) {
    await Navigator.of(context).pushNamed(
      PhantomScreen.route,
      arguments: ChatArrival(sessionId: plot.sessionId!, ask: ask),
    );
  } else {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OutlinePage(plotId: plot.id)));
  }
  // A rename, a board deleted or a conversation thrown away moves the list.
  if (context.mounted) ref.invalidate(plotsProvider(projectId));
}

/// Cards started by hand: the board picker, where a board is started on a
/// structure or blank.
Future<void> openBoardPicker(BuildContext context, WidgetRef ref) async {
  final projectId = ProjectScope.of(context);
  ref.read(openBoardProvider(projectId).notifier).close();
  await openMaraPage(context, MaraPage.cards);
  // A board started there is a plot of its own.
  if (context.mounted) ref.invalidate(plotsProvider(projectId));
}

/// Start a plot with no model run — an outline by hand, or any conversation
/// (a found line talked through included) — and open it. Gated as the desk's
/// `useStartPlot` callers: an outline on its page's padlock, a conversation
/// on the chat room's, then the chat's allowance.
Future<void> startPlot(
  BuildContext context,
  WidgetRef ref, {
  required PlotMode mode,
  String? name,
  PlotCandidate? line,
  String? ask,
}) async {
  final projectId = ProjectScope.of(context);
  if (mode == PlotMode.chat) {
    final chat = ref.read(capabilityProvider(roomFor(RoomKey.phantom).capability));
    if (!chat.granted) return explainLock(context, chat, roomFor(RoomKey.phantom).title);
    final snapshot = ref.read(quotaProvider).value;
    final quota = chatQuotaFor(snapshot);
    if (quota.exhausted) return reportQuotaSpent(quota.feature, snapshot: snapshot);
  } else {
    final outline = ref.read(capabilityProvider('mara.authored_outline'));
    if (!outline.granted) return explainLock(context, outline, 'Outline');
  }

  try {
    final plot = await createPlot(
      projectId,
      mode: mode,
      name: line?.name ?? name,
      about: line?.about,
      line: line?.line,
      candidateKey: line?.key,
    );
    ref.invalidate(plotsProvider(projectId));
    if (mode == PlotMode.chat) ref.invalidate(chatSessionsProvider(projectId));
    if (context.mounted) await openPlot(context, ref, plot, ask: ask);
  } catch (e) {
    if (context.mounted) await _notStarted(context, e);
  }
}

/// Start the plot of the book's series on a shape, with no model run, and open
/// it. Gated as the page it opens on is.
Future<void> startSeriesPlot(BuildContext context, WidgetRef ref, SeriesPlotChoice choice) async {
  final projectId = ProjectScope.of(context);
  final cards = choice.mode == PlotMode.cards;
  final gate = ref.read(capabilityProvider(cards ? 'mara.cards' : 'mara.authored_outline'));
  if (!gate.granted) return explainLock(context, gate, cards ? 'Cards' : 'Outline');
  try {
    final plot = await createSeriesPlot(
      projectId,
      mode: choice.mode,
      templateId: choice.templateId,
      books: choice.books,
      name: cards ? 'Series board' : 'Series outline',
    );
    ref.invalidate(plotsProvider(projectId));
    ref.invalidate(storyMapsProvider(projectId));
    if (context.mounted) await openPlot(context, ref, plot);
  } catch (e) {
    if (context.mounted) await _notStarted(context, e);
  }
}

Future<void> _notStarted(BuildContext context, Object e) async {
  if (reportQuotaRefusal(e)) return;
  await showNoticeModal(
    context,
    eyebrow: 'Mara',
    title: "Couldn't start the plot.",
    action: 'OK',
    children: [NoticeText('Check your connection and try again. ${messageFor(e)}')],
  );
}

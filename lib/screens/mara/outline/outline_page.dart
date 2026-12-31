import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mara/plots.dart';
import '../../../mara/providers.dart';
import '../../../server/errors.dart';
import '../../../ui/state_screen.dart';
import '../../project/project_root.dart';
import '../mara_page_frame.dart';
import 'outline_page_body.dart';

/// The Outline: a plan in the author's prose — one of the book's outline
/// plots when [plotId] names one, else the book's main outline. Read once as
/// the page opens; the editor is theirs from then on.
class OutlinePage extends ConsumerWidget {
  const OutlinePage({super.key, this.plotId});
  final String? plotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final plotId = this.plotId;
    final outline = ref.watch(authoredOutlineProvider(projectId));
    final plot = plotId == null ? null : ref.watch(plotProvider((projectId: projectId, plotId: plotId)));
    final text = plot == null ? outline.value?.text : (plot.hasValue ? plot.requireValue.text ?? '' : null);
    if (text != null && outline.hasValue) {
      return OutlinePageBody(
        projectId: projectId,
        plotId: plotId,
        title: plot?.value?.name,
        series: plot?.value?.isSeries ?? false,
        initial: text,
      );
    }
    final error = plot?.error ?? outline.error;
    return MaraPageFrame(
      title: 'Outline',
      child: error != null
          ? StateScreen(
              message: "Couldn't read the outline",
              detail: messageFor(error),
              actionLabel: 'Try again',
              onAction: () {
                ref.invalidate(authoredOutlineProvider(projectId));
                if (plotId != null) ref.invalidate(plotProvider((projectId: projectId, plotId: plotId)));
              },
            )
          : const StateScreen(spinner: true, message: 'Reading the outline…'),
    );
  }
}

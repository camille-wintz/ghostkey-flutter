import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../autosave/field_autosave.dart';
import '../server/plan/api.dart';
import '../server/plots/api.dart';
import 'plots.dart';
import 'providers.dart';

/// An outline's prose as a field that saves itself — the one way the Outline
/// page and the chat's review write it. [plotId] names one of the book's
/// outline plots (its PATCH); null is the book's main outline, through the
/// authored-outline PUT. The text goes alone (both writes are partial), so a
/// proposal being reviewed elsewhere is left to the server's rule. Takes the
/// container: the last keystroke is flushed as the page goes.
FieldAutosave outlineAutosave(ProviderContainer container, String projectId, String initial, {String? plotId}) =>
    FieldAutosave(
      initial: initial,
      save: (text) async {
        if (plotId == null) {
          await putAuthoredOutlineText(projectId, text);
        } else {
          await patchPlotText(projectId, plotId, text);
          container.invalidate(plotsProvider(projectId));
        }
        container.invalidate(authoredOutlineProvider(projectId));
      },
    );

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../server/dto/plots.dart';

/// Each way of working a plot, as its row's mark — the desk's `PLOT_MODE_ICONS`.
IconData plotModeIcon(PlotMode mode) => switch (mode) {
  PlotMode.outline => LucideIcons.listTree,
  PlotMode.cards => LucideIcons.layoutGrid,
  PlotMode.chat => LucideIcons.messagesSquare,
};

/// What a plot with no `about` says under its name.
String plotModeLabel(PlotMode mode) => switch (mode) {
  PlotMode.outline => 'Outline',
  PlotMode.cards => 'Cards',
  PlotMode.chat => 'Conversation',
};

/// The kinds of plot line, as the found list's folders name them.
String plotLineLabel(String line) => switch (line) {
  'main' => 'Main plot',
  'romance' => 'Romance',
  'mystery' => 'Mystery',
  'character' => 'Characters',
  _ => 'Other threads',
};

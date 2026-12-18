import 'package:flutter/painting.dart';

import '../ds/tokens.dart';
import '../server/dto/bible.dart';

/// One step of the accent ramp per entity type — the desktop's `TYPE_TONE`.
/// Types need to separate at a glance, but hue in this app means state,
/// never category, so they separate by lightness along the one blue. The
/// world's four share a tab, so those four take four different steps.
Color typeTone(BibleEntityType type) => switch (type) {
  BibleEntityType.character => Ds.accent300,
  BibleEntityType.place => Ds.accent,
  BibleEntityType.magic => Ds.accent200,
  BibleEntityType.creature => Ds.accent400,
  BibleEntityType.organization => Ds.accent300,
  BibleEntityType.term => Ds.accent600,
};

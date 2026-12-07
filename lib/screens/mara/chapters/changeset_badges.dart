import 'dart:ui';

import '../../../ds/tokens.dart';
import '../../../server/dto/plan.dart';

/// Hue is state: red for a chapter about to go, amber for one about to be
/// retold, the accent for one about to be added.
({String label, Color color}) opBadge(ChangesetOp op) => switch (op) {
      ChangesetRemove() => (label: 'Removed', color: Ds.destructive),
      ChangesetRewrite() => (label: 'Rewritten', color: Ds.attention),
      ChangesetAdd() => (label: 'New', color: Ds.accent),
    };

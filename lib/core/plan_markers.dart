import 'package:flutter/painting.dart';

import '../ds/tokens.dart';
import '../server/dto/projects.dart';

/// What a chapter owes, as a colour. The hues are fixed across the suite
/// (`--color-plan-*`), so a chapter reads the same in Mara's Chapters, the
/// manuscript band on Apparition's home and Apparition's list. A new kind the desktop adds reads here as no dot
/// rather than a wrong one.
class PlanMarker {
  const PlanMarker({required this.color, required this.label, required this.kind});
  final Color color;

  /// What is owed; null when the plan marks the chapter finished.
  final PlanActionKind? kind;

  /// What the dot means, for the row's accessibility label.
  final String label;
}

Color planColor(PlanActionKind kind) => switch (kind) {
  PlanActionKind.write => Ds.planWrite,
  PlanActionKind.rewrite => Ds.planRewrite,
  PlanActionKind.lineEdit => Ds.planLine,
  // No hue: moving a chapter doesn't change a word of it.
  PlanActionKind.move => Ds.mid,
  PlanActionKind.delete => Ds.destructive,
};

/// document id → marker. Work owed outranks the finished mark. A row with
/// neither, or one the plan has never linked to a document, gets nothing.
Map<String, PlanMarker> planMarkers(ProjectPlan? plan) {
  final markers = <String, PlanMarker>{};
  for (final chapter in plan?.chapters ?? const <PlanChapter>[]) {
    final documentId = chapter.documentId;
    if (documentId == null || documentId.isEmpty) continue;
    final kind = chapter.action;
    if (kind != null) {
      markers[documentId] = PlanMarker(color: planColor(kind), label: kind.label, kind: kind);
    } else if (chapter.done) {
      markers[documentId] = PlanMarker(color: Ds.done, label: 'Done', kind: null);
    }
  }
  return markers;
}

/// One mark a list of chapters carries, and how many of them carry it.
typedef PlanTally = ({PlanMarker marker, int count});

const List<PlanActionKind?> _tallyOrder = [
  PlanActionKind.lineEdit,
  PlanActionKind.rewrite,
  PlanActionKind.write,
  PlanActionKind.move,
  PlanActionKind.delete,
  null,
];

/// The marks on [docs], one of each: what is owed first, what is done last.
List<PlanTally> planTallies(Map<String, PlanMarker> markers, List<DocumentSummary> docs) {
  final worn = [for (final doc in docs) ?markers[doc.id]];
  return [
    for (final kind in _tallyOrder)
      if (worn.where((m) => m.kind == kind).toList() case [final first, ...] && final all)
        (marker: first, count: all.length),
  ];
}

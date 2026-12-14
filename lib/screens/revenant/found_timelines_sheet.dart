import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../ui/page_row.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';

/// What the author did on the found list: picked a timeline, or asked to find
/// again (`pick: null`). Null when the sheet was closed.
typedef FoundTimelinesAnswer = ({TimelineCandidate? pick});

/// The folders, in the order the desk's library lists them. The story is the
/// main plot, so it opens the first.
const List<({String label, List<CandidateKind> kinds})> _folders = [
  (label: 'Plot', kinds: [CandidateKind.story, CandidateKind.plot]),
  (label: 'Action sequence', kinds: [CandidateKind.sequence]),
  (label: 'Mysteries', kinds: [CandidateKind.mystery]),
  (label: 'Characters', kinds: [CandidateKind.character]),
  (label: 'History', kinds: [CandidateKind.history]),
];

/// The timelines Find saw in the book, by kind, each a row that adds it — the
/// desk's library as a sheet. One already added is marked and can't be added
/// twice. Finding again replaces the list.
Future<FoundTimelinesAnswer?> showFoundTimelinesSheet(
  BuildContext context, {
  required List<TimelineCandidate> candidates,
}) => showGkSheet<FoundTimelinesAnswer>(
  context,
  header: SheetHeader(eyebrow: 'Timelines in your book', onClose: () => Navigator.of(context).pop()),
  builder: (sheet) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (candidates.any((c) => c.kind == CandidateKind.story && !c.added))
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: Text(
                'Start with the story: the others are dated from its chapters.',
                style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          for (final folder in _folders)
            if (candidates.where((c) => folder.kinds.contains(c.kind)).toList() case final here
                when here.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.fromLTRB(8, 10, 8, 4), child: Eyebrow(folder.label)),
              for (final c in here) _FoundRow(c, onPick: () => Navigator.of(sheet).pop((pick: c))),
            ],
          const SizedBox(height: 12),
          PageRow(
            icon: LucideIcons.refreshCw,
            label: 'Find timelines',
            description: 'Read the book for timelines again — this list is replaced',
            descriptionLines: 3,
            onOpen: () => Navigator.of(sheet).pop((pick: null)),
          ),
        ],
      ),
    ),
  ),
);

class _FoundRow extends StatelessWidget {
  const _FoundRow(this.candidate, {required this.onPick});
  final TimelineCandidate candidate;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final c = candidate;
    final row = PageRow(
      icon: c.added ? LucideIcons.check : LucideIcons.plus,
      label: c.name,
      description: [
        if (c.about.isNotEmpty) c.about,
        if (c.added) 'added' else if (c.timelineId != null) 'adds to yours',
      ].join(' · '),
      descriptionLines: 4,
      onOpen: onPick,
    );
    return c.added ? Opacity(opacity: 0.45, child: IgnorePointer(child: row)) : row;
  }
}

import 'package:flutter/material.dart';

import '../../core/story_time.dart';
import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../timelines/point_draft.dart';
import '../../ui/field.dart';
import '../../ui/text.dart';

/// When the event happens, large, over the one field it is typed in: a date,
/// a length after the event before it, or words the server works out.
class PointWhen extends StatelessWidget {
  const PointWhen({super.key, required this.draft, required this.timelines});
  final PointDraft draft;
  final List<Timeline> timelines;

  /// What a typed length counts from: the dated event before it on its track.
  String? get _before {
    final track = timelines.where((t) => t.id == draft.stored.timelineId).firstOrNull?.points ?? const [];
    final before = track.takeWhile((p) => p.id != draft.stored.id).where((p) => p.at != null).lastOrNull;
    if (before == null) return null;
    return before.bare ? 'chapter “${before.chapter?.title ?? ''}”' : before.title;
  }

  @override
  Widget build(BuildContext context) {
    final point = draft.stored;
    final at = point.at, endAt = point.endAt, before = _before;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          at == null ? 'Not dated yet' : formatDate(at, point.precision),
          style: DsStyle.prose(
            DsText.display,
            color: at == null ? Ds.attention300 : Ds.hi,
          ).copyWith(fontSize: 30, height: 36 / 30),
        ),
        if (at != null && endAt != null && endAt != at)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: UiText('until ${formatDate(endAt, point.precision)}', color: Ds.soft),
          ),
        const SizedBox(height: 12),
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) {
            if (!focused) draft.save(withDate: true);
          },
          child: Semantics(
            label: 'When',
            child: GkField(
              controller: draft.when,
              placeholder: before == null ? '14 March 1789' : '“3 days”, “after the duel”',
              autocorrect: false,
              enabled: !draft.reading,
              maxLength: 300,
              textInputAction: TextInputAction.done,
            ),
          ),
        ),
        const SizedBox(height: 6),
        UiText(
          draft.reading
              ? 'Working out when that is…'
              : before == null
              ? 'A date: 14 March 1998, March 1998, year 312.'
              : 'A date, how long after $before, or words like “the night before the duel”.',
          step: DsText.ui,
          color: Ds.low,
        ),
      ],
    );
  }
}

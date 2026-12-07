import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/story_time.dart';
import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../ui/sheet.dart';

/// One event, read: its name, when it happens, why that time when it was
/// worked out, the chapter that tells it and the other timelines it is on.
Future<void> showPointSheet(
  BuildContext context, {
  required TimelinePoint point,
  required List<Timeline> timelines,
  required Map<String, int> chapterNumber,
}) {
  final home = timelines.indexWhere((t) => t.id == point.timelineId);
  return showGkSheet<void>(
    context,
    header: SheetHeader(
      eyebrow: home >= 0 ? timelines[home].name : 'Timeline',
      onClose: () => Navigator.of(context).pop(),
    ),
    builder: (context) => _PointBody(point: point, timelines: timelines, home: home, chapterNumber: chapterNumber),
  );
}

class _PointBody extends StatelessWidget {
  const _PointBody({required this.point, required this.timelines, required this.home, required this.chapterNumber});

  final TimelinePoint point;
  final List<Timeline> timelines;
  final int home;
  final Map<String, int> chapterNumber;

  @override
  Widget build(BuildContext context) {
    final at = point.at;
    final title = point.title.isNotEmpty ? point.title : (point.chapter?.title ?? 'Chapter');
    final number = point.documentId != null ? chapterNumber[point.documentId] : null;
    final chapter = point.chapter;
    final also = [
      for (final id in point.alsoOn)
        if (timelines.indexWhere((t) => t.id == id) case final i when i >= 0) (name: timelines[i].name, index: i),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 4, DsGeom.panelPad, DsGeom.panelPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: DsStyle.prose(DsText.title, color: Ds.hi)),
          const SizedBox(height: 16),
          Text(
            at == null ? 'Not dated yet' : formatDate(at, point.precision),
            style: DsStyle.prose(
              DsText.display,
              color: at == null ? Ds.attention300 : Ds.hi,
            ).copyWith(fontSize: 30, height: 36 / 30),
          ),
          if (at != null && point.endAt != null && point.endAt != at)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'until ${formatDate(point.endAt!, point.precision)}',
                style: DsStyle.ui(DsText.body, color: Ds.soft),
              ),
            ),
          if (point.workedOut case final why? when why.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Icon(LucideIcons.sparkles, size: 15, color: Ds.accent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Worked out: $why',
                      style: DsStyle.prose(
                        DsText.body,
                        color: Ds.mid,
                      ).copyWith(fontSize: 16, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (chapter != null)
            _Fact(
              label: 'Told in',
              child: Text(
                [if (number != null) 'Chapter $number', chapter.title].join(' · '),
                style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w500),
              ),
            ),
          if (also.isNotEmpty)
            _Fact(
              label: 'Also on',
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final lane in also)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Ds.track(lane.index)),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          lane.name,
                          style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w500),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          if (point.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(point.notes, style: DsStyle.ui(DsText.body, color: Ds.soft)),
          ],
          if (point.quote case final quote? when quote.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              '“$quote”',
              style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontSize: 16, fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }
}

/// One fact about the event, on its own surface step.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    constraints: const BoxConstraints(minHeight: DsGeom.row),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(color: Ds.surf, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(label, style: DsStyle.ui(DsText.ui, color: Ds.low)),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

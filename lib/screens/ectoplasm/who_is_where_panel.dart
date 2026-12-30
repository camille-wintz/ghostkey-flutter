import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_marks.dart';
import '../../ectoplasm/map_places.dart';
import '../../ectoplasm/maps.dart';
import '../../ectoplasm/whereabouts.dart';
import '../../ectoplasm/who_is_where.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../veil/roster.dart' show titleCase;
import 'chapter_slider.dart';
import 'map_controls.dart';
import 'map_panel.dart';
import 'person_button.dart';
import 'who_first_read.dart';

/// Who is where on a map: a chapter at a time with everyone it leaves there,
/// or one person's way through a range of them.
class WhoIsWherePanel extends ConsumerWidget {
  const WhoIsWherePanel({super.key, required this.mapKey, required this.map, required this.nav});
  final MapKey mapKey;
  final MapDetail map;
  final Widget nav;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(placeIndexProvider(mapKey.projectId));
    final run = ref.watch(placeIndexRunProvider(mapKey.projectId));
    final value = index.value;
    if (value == null) {
      if (index.isLoading) {
        return MapPanel(
          nav: nav,
          children: const [MapPanelHead(title: "Who's where", line: 'Looking for everyone…')],
        );
      }
      return WhoFirstRead(
        running: run.running,
        step: run.progress?.label,
        error: run.error ?? (index.hasError ? messageFor(index.error!) : null),
        onRead: () => ref.read(placeIndexRunProvider(mapKey.projectId).notifier).read(),
        nav: nav,
      );
    }
    final count = value.chapters.length;
    if (count == 0) {
      return MapPanel(
        nav: nav,
        children: const [MapPanelHead(title: "Who's where", line: 'Your book has no chapters to read yet.')],
      );
    }

    final selection = ref.watch(whoIsWhereProvider(mapKey));
    final who = ref.read(whoIsWhereProvider(mapKey).notifier);
    final span = spanOf(selection, count);
    final positions = positionsFor(map.drawing, value, selection);
    final cast = castOf(value);
    final followed = selection.range && positions != null ? followedIn(positions, selection) : null;
    final people = positions == null
        ? const <String>[]
        : selection.range
        ? peopleAcross(positions)
        : [for (final g in positions.placed) ...g.names];
    final faces = facesOf(people, cast);

    return MapPanel(
      gap: 4,
      nav: nav,
      children: [
        if (selection.range)
          MapPanelHead(
            title: span.first == span.last
                ? 'Chapter ${span.first + 1}'
                : 'Chapters ${span.first + 1}–${span.last + 1}',
            line: followed == null ? 'Nobody these chapters place is on this map' : 'Following ${titleCase(followed)}',
          )
        else
          MapPanelHead(
            title: chapterName(value.chapters[span.first].chapter) ?? 'Chapter ${span.first + 1}',
            line: 'Chapter ${span.first + 1} of $count',
            actions: [
              MapIconButton(
                icon: LucideIcons.chevronLeft,
                label: 'Previous chapter',
                onPressed: span.first > 0 ? () => who.show(span.first - 1) : null,
              ),
              MapIconButton(
                icon: LucideIcons.chevronRight,
                label: 'Next chapter',
                onPressed: span.first < count - 1 ? () => who.show(span.first + 1) : null,
              ),
            ],
          ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: ChapterSlider(
                count: count,
                at: selection.chapter.clamp(0, count - 1),
                until: selection.range ? (selection.until ?? count - 1).clamp(0, count - 1) : null,
                onAt: who.show,
                onUntil: who.showUntil,
              ),
            ),
            MapTextButton(
              label: selection.range ? 'One chapter' : 'A range',
              padding: 6,
              onPressed: () => who.setRange(!selection.range, count),
            ),
          ],
        ),
        if (people.isNotEmpty)
          MapSideways(
            spread: !selection.range,
            gap: 16,
            children: [
              for (final (i, name) in people.indexed)
                PersonButton(
                  name: titleCase(name),
                  face: faces[i],
                  followed: name == followed,
                  onPressed: () => who.follow(name, count),
                ),
            ],
          )
        else if (!selection.range)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: MapQuiet(
              positions == null ? "This chapter hasn't been read yet." : 'Nobody this chapter places is on this map.',
            ),
          ),
        if (!selection.range && positions != null && positions.offMap.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Elsewhere: ${positions.offMap.map((o) => '${titleCase(o.name)}, in ${o.place}').join('; ')}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.ui(DsText.ui, color: Ds.mid),
            ),
          ),
        if (run.running)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: MapQuiet(run.progress?.label ?? 'Reading the chapters edited since…', color: Ds.accent300),
          ),
      ],
    );
  }
}

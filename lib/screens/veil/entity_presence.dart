import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/projects.dart';
import '../../veil/chapter_runs.dart';
import 'chapter_run_row.dart';

/// Where in the book this entity actually is, down the page — the desk's
/// `BibleEntityPresence`: how many chapters it is in, as a figure with soft
/// words beside it, then each unbroken stretch of chapters as one entry on a
/// line, a long absence said in words. The question behind it is "does he
/// vanish for the whole middle act".
class EntityPresence extends StatelessWidget {
  const EntityPresence({super.key, required this.entity, required this.chapters});
  final BibleEntity entity;

  /// The book's chapters, folders flattened, in reading order.
  final List<DocumentSummary> chapters;

  @override
  Widget build(BuildContext context) {
    final (:runs, :total, :appearing) = chapterRuns(chapters, entity.chapters);
    // One chapter has no line to read: just say where, as the same quiet mark.
    if (appearing == 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: Ds.edgeHi),
            borderRadius: BorderRadius.circular(DsGeom.radius),
          ),
          child: Text(
            'Present in chapter ${runs.first.range}',
            style: DsStyle.ui(const DsStep(12, 16), weight: FontWeight.w600, color: Ds.soft),
          ),
        ),
      );
    }
    return Semantics(
      label: 'Appears in $appearing of $total chapters',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$appearing',
                style: DsStyle.prose(DsText.title, weight: FontWeight.w600, color: Ds.hi),
              ),
              const SizedBox(width: 8),
              Text(
                total == 1 ? 'of 1 chapter' : 'of $total chapters',
                style: DsStyle.prose(DsText.prose, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
              ),
            ],
          ),
          if (runs.isNotEmpty) const SizedBox(height: 12),
          for (final (i, run) in runs.indexed) ...[
            if (i > 0) const SizedBox(height: 4),
            ChapterRunRow(run: run, last: i == runs.length - 1),
          ],
        ],
      ),
    );
  }
}

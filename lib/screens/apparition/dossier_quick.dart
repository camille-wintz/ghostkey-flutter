import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/dot.dart';
import '../../veil/quick_facts.dart';

/// The prose every quick answer is set in.
const _step = DsStep(17, 25);

/// One labelled line. Every row shares the label column, so what is said lines
/// up from the last time down to the conflict.
class QuickRow extends StatelessWidget {
  const QuickRow({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      SizedBox(
        width: 76,
        child: Text(label, style: DsStyle.ui(DsText.ui, color: Ds.low)),
      ),
      const SizedBox(width: 14),
      Expanded(child: child),
    ],
  );
}

/// A soft italic line: who the card is, or that there is nothing yet.
class QuickLine extends StatelessWidget {
  const QuickLine(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: DsStyle.prose(_step, color: Ds.soft).copyWith(fontStyle: FontStyle.italic));
}

/// A line that is being read: the room it will take.
class QuickWaiting extends StatelessWidget {
  const QuickWaiting({super.key, this.width = 1});

  /// Of the room there is.
  final double width;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: Alignment.centerLeft,
    widthFactor: width,
    child: Container(
      height: 16,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(color: Ds.veilHi, borderRadius: BorderRadius.circular(4)),
    ),
  );
}

/// Where the story left it: what a character was doing and wanted the last
/// time a chapter had them, what was going on in a place or came of a term —
/// or that this is the first time. The desk's `PeekLastSeen`.
class QuickLastSeen extends StatelessWidget {
  const QuickLastSeen({super.key, required this.type, required this.lastSeen, required this.reading});
  final BibleEntityType type;
  final EntityLastSeen? lastSeen;
  final bool reading;

  /// Nothing to draw: the chapter was read and said nothing.
  static bool hasContent(EntityLastSeen? seen, {required bool reading}) =>
      seen == null || reading || seen.doing.isNotEmpty || seen.wanted.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final seen = lastSeen;
    final character = type == BibleEntityType.character;
    if (seen == null) {
      return _section(
        Ds.attention,
        'First time on the page',
        QuickLine(character ? 'No chapter before this one has them in it.' : 'No chapter before this one mentions it.'),
      );
    }
    final waiting = reading && seen.doing.isEmpty && seen.wanted.isEmpty;
    final book = seen.book;
    Widget said(String text, [double width = 1]) =>
        waiting ? QuickWaiting(width: width) : Text(text, style: DsStyle.prose(_step, color: Ds.ink));
    return _section(
      Ds.accent,
      book == null ? 'Last time, in ${seen.chapter}' : 'Last time, in ${seen.chapter} of $book',
      !character
          ? said(seen.doing)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                if (waiting || seen.doing.isNotEmpty) QuickRow(label: 'Doing', child: said(seen.doing)),
                if (waiting || seen.wanted.isNotEmpty) QuickRow(label: 'Wanted', child: said(seen.wanted, 0.75)),
              ],
            ),
    );
  }

  Widget _section(Color tone, String title, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Dot(color: tone),
          const SizedBox(width: 10),
          Expanded(child: Text(title.toUpperCase(), style: DsStyle.eyebrow())),
        ],
      ),
      const SizedBox(height: 10),
      child,
    ],
  );
}

/// Goal, motivation, conflict: what they're after in the world upright, what
/// goes on inside them in italic. An answer the author never confirmed says it
/// is the dossier's, once for all of them when all of them are.
class QuickGmc extends StatelessWidget {
  const QuickGmc({super.key, required this.rows});
  final List<QuickGmcRow> rows;

  @override
  Widget build(BuildContext context) {
    final allSuggested = rows.every((row) => row.answers.every((a) => a.suggested));
    final source = Text('from the dossier', style: DsStyle.ui(DsText.ui, color: Ds.low));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        for (final row in rows)
          QuickRow(
            label: row.question,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final a in row.answers) ...[
                  Text(
                    a.text,
                    style: a.side == 'Internal'
                        ? DsStyle.prose(_step, color: Ds.mid).copyWith(fontStyle: FontStyle.italic)
                        : DsStyle.prose(_step, color: Ds.ink),
                  ),
                  if (a.suggested && !allSuggested) source,
                ],
              ],
            ),
          ),
        if (allSuggested) QuickRow(label: '', child: source),
      ],
    );
  }
}

/// What the dossier knows about a place or a term, under the labels it picked
/// for it ("Known for", "Runs on", "Forbids").
class QuickFacts extends StatelessWidget {
  const QuickFacts({super.key, required this.facts});
  final List<DossierGlanceItem> facts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      for (final fact in facts)
        QuickRow(
          label: fact.label,
          child: Text(fact.value, style: DsStyle.prose(_step, color: Ds.ink)),
        ),
    ],
  );
}

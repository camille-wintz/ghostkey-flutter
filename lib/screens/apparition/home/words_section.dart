import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../rewards/ledger.dart';
import '../../../rewards/providers.dart';
import 'home_section.dart';
import 'soft_line.dart';
import 'word_columns.dart';
import 'word_range_switch.dart';

/// The author's words over a week, a month or a year. Counts words put down:
/// added and rewritten land here, cuts don't, so revising still reads as work.
///
/// The AUTHOR's, not this book's: every book added up, the same figure the
/// daily target is measured against. The week and month share one 30-day read;
/// the year asks for its 365 days only while it is the one shown.
class WordsSection extends ConsumerStatefulWidget {
  const WordsSection({super.key});

  @override
  ConsumerState<WordsSection> createState() => _WordsSectionState();
}

class _WordsSectionState extends ConsumerState<WordsSection> {
  WordRange _range = WordRange.week;

  String get _span => switch (_range) {
    WordRange.week => 'this week',
    WordRange.month => 'this month',
    WordRange.year => 'this year',
  };

  @override
  Widget build(BuildContext context) {
    final shown = ref.watch(rewardsProvider(daysFor(_range)));
    final rewards = shown.value;
    final columns = rewards == null ? null : wordColumns(rewards.days, _range, rewards.metDays.toSet());

    return HomeSection(
      eyebrow: 'Words',
      lead: columns == null
          ? null
          : Text.rich(
              TextSpan(
                text: formatWords(columnsTotal(columns)),
                style: DsStyle.prose(DsText.title).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                children: [
                  TextSpan(
                    text: ' $_span',
                    style: SoftLine.style.copyWith(fontSize: DsText.title.size),
                  ),
                ],
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          WordRangeSwitch(value: _range, onChanged: (range) => setState(() => _range = range)),
          if (columns != null)
            // Keyed by its span, so a new one rises into place.
            WordColumns(key: ValueKey(_range), columns: columns, range: _range, target: rewards!.target)
          else
            SizedBox(
              height: WordColumns.height,
              child: Center(child: SectionNote(shown.hasError ? "The ledger didn't load." : 'Loading…')),
            ),
        ],
      ),
    );
  }
}

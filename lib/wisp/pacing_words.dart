import '../core/chapter_title.dart';
import '../core/words.dart';
import '../server/dto/wisp.dart';

// The pacing report's words, shared by its page and its markdown so the two
// never name a verdict differently. The desk's `wisp/tasks/analyses/pacing.ts`.

const String hookTitle = 'Engaging the reader';
const String riseTitle = 'Tension rising';
const String resolutionTitle = 'The resolution';
const String tipsTitle = 'Keeping the reader engaged';

String paceLabel(PacingPace pace) => switch (pace) {
  PacingPace.quick => 'Quick',
  PacingPace.steady => 'Steady',
  PacingPace.slow => 'Slow',
};

String connectionLabel(PacingConnection c) => switch (c) {
  PacingConnection.tight => 'Tight',
  PacingConnection.partial => 'Partly tied',
  PacingConnection.loose => 'Loose',
};

/// "Chapter 3 · 8 400 words in (12%)" — with only what the report could count.
String milestoneWhere(PacingMilestone m) {
  final wordsIn = m.wordsIn;
  if (wordsIn == null) return chapterLabel(m.chapter);
  final share = m.share == null ? '' : ' (${(m.share! * 100).round()}%)';
  return '${chapterLabel(m.chapter)} · ${formatWords(wordsIn)} words in$share';
}

String actSpan(PacingAct act, [String arrow = ' → ']) =>
    act.from == act.to ? chapterLabel(act.from) : '${chapterLabel(act.from)}$arrow${chapterLabel(act.to)}';

import '../server/dto/bible.dart';

/// One answer of a character's GMC. [suggested] is the dossier's, which the
/// author has not made theirs.
typedef QuickAnswer = ({String side, String text, bool suggested});
typedef QuickGmcRow = ({String question, List<QuickAnswer> answers});

/// Veil's grid also asks about the wound and the arc. Beside a chapter these
/// three are what a scene is written from.
const quickQuestions = ['Goal', 'Motivation', 'Conflict'];

/// Facts of a place or a term shown first; a dossier may answer more.
const _factsMax = 4;

QuickAnswer? _answer(BibleEntity entity, Map<String, String> suggested, String side, String question) {
  final label = gmcLabel(side, question);
  final own = entity.gmc[label]?.trim() ?? '';
  final text = own.isNotEmpty ? own : (suggested[label] ?? '');
  return text.isEmpty ? null : (side: side, text: text, suggested: own.isEmpty);
}

Map<String, String> _byLabel(List<DossierGlanceItem> glance) => {for (final c in glance) c.label: c.value.trim()};

/// A character's goal, motivation and conflict: the author's answer in each
/// cell, the dossier's where they left it empty. Questions nobody answered are
/// out, and so is every other kind of card. The desk's `gmcRows` beside a
/// chapter.
List<QuickGmcRow> quickGmc(BibleEntity entity, List<DossierGlanceItem> glance) {
  if (entity.type != BibleEntityType.character) return const [];
  final suggested = _byLabel(glance);
  return [
    for (final question in quickQuestions)
      (question: question, answers: [for (final side in glanceGmcSides) ?_answer(entity, suggested, side, question)]),
  ].where((row) => row.answers.isNotEmpty).toList();
}

/// What the dossier knows of a place or a term at a glance, first few first.
List<DossierGlanceItem> quickFacts(BibleEntity entity, List<DossierGlanceItem> glance) =>
    entity.type == BibleEntityType.character ? const [] : glance.take(_factsMax).toList();

/// What the glance still has to say under the quick facts: a character's
/// wound and arc, and the facts past the first few of anything else.
List<DossierGlanceItem> glanceRest(BibleEntity entity, List<DossierGlanceItem> glance) {
  if (entity.type != BibleEntityType.character) return glance.skip(_factsMax).toList();
  final suggested = _byLabel(glance);
  return [
    for (final question in glanceGmcQuestions)
      if (!quickQuestions.contains(question))
        for (final side in glanceGmcSides)
          if (_answer(entity, suggested, side, question) case final a?)
            DossierGlanceItem(label: gmcLabel(side, question), value: a.text),
  ];
}

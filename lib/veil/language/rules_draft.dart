import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../server/bible/glossary.dart';
import 'glossary.dart';

class RulesDraftState {
  const RulesDraftState({this.draft, this.reading = false, this.error});

  /// The rules as they came back, until they are kept or put away.
  final String? draft;
  final bool reading;
  final String? error;
}

/// The rules read off the words, shown before they are kept. Nothing is on
/// the card until the author keeps them ([withRules]).
class RulesDraft extends Notifier<RulesDraftState> {
  RulesDraft(this.target);
  final LanguageTarget target;

  @override
  RulesDraftState build() => const RulesDraftState();

  Future<void> deduce() async {
    if (state.reading) return;
    state = const RulesDraftState(reading: true);
    try {
      final rules = await languageRead(ref, () => deduceLanguageRules(target.projectId, target.entityId));
      if (ref.mounted) state = RulesDraftState(draft: rules);
    } catch (e) {
      if (ref.mounted) state = RulesDraftState(error: languageError(e));
    }
  }

  void discard() => state = const RulesDraftState();
}

final rulesDraftProvider = NotifierProvider.autoDispose.family<RulesDraft, RulesDraftState, LanguageTarget>(
  RulesDraft.new,
);

/// The card's text with the rules read off its words after what is there.
String withRules(String notes, String rules) {
  final before = notes.trim();
  return before.isEmpty ? rules : '$before\n\n$rules';
}

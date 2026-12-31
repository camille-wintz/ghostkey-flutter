import 'selected_text.dart';

/// Text ready for the page, in the book's typography, and the range it takes.
class Rewrite {
  const Rewrite({required this.from, required this.to, required this.original, required this.text, required this.sent});
  final int from;
  final int to;

  /// What the range holds now.
  final String original;

  /// What it will hold: what is shown is what is written.
  final String text;

  /// The answer as the server gave it.
  final String sent;
}

/// What came of asking.
sealed class InlineEditAnswer {
  const InlineEditAnswer(this.kind);
  final InlineEditKind kind;
}

class Asking extends InlineEditAnswer {
  const Asking(super.kind);
}

class Failed extends InlineEditAnswer {
  const Failed(super.kind, this.line);
  final String line;
}

enum MoreVersions { ready, loading, ended }

class Versions extends InlineEditAnswer {
  const Versions(this.versions, {this.more = MoreVersions.ready, this.failure}) : super(InlineEditKind.rephrase);
  final List<Rewrite> versions;
  final MoreVersions more;

  /// Why the list ended early.
  final String? failure;
}

class OtherWords extends InlineEditAnswer {
  const OtherWords(this.words) : super(InlineEditKind.thesaurus);

  /// Each in its sentence, with what shifts with it (or nothing).
  final List<({Rewrite rewrite, String note})> words;
}

class DialogueSet extends InlineEditAnswer {
  const DialogueSet(this.rewrite) : super(InlineEditKind.dialogue);

  /// Null when it was already set right.
  final Rewrite? rewrite;
}

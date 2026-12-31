import 'package:flutter/widgets.dart';

import '../../../core/word_changes.dart';
import '../../../ds/tokens.dart';
import '../../../inline_edit/answer.dart';
import '../../../ui/press.dart';
import 'tray_line.dart';

/// How far from the list's end still counts as reached, so more versions are
/// on their way before the reader gets there.
const double _nearEnd = 120;

/// A rephrase's versions, then the way to five more: pressed, or reached by
/// scrolling. Only by scrolling — a list too short to scroll reaches nothing,
/// so nothing is paid for unasked.
class VersionRows extends StatelessWidget {
  const VersionRows({super.key, required this.answer, required this.onPick, required this.onMore});
  final Versions answer;
  final ValueChanged<Rewrite> onPick;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollUpdateNotification>(
    onNotification: (scroll) {
      if ((scroll.scrollDelta ?? 0) > 0 && scroll.metrics.extentAfter < _nearEnd) onMore();
      return false;
    },
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final version in answer.versions) RewriteRow(rewrite: version, onPick: onPick),
          if (answer.failure case final failure?) TrayLine(failure),
          switch (answer.more) {
            MoreVersions.ready => _Row(
              onPressed: onMore,
              child: Text('More versions', style: DsStyle.ui(DsText.ui, color: Ds.soft)),
            ),
            MoreVersions.loading => const TrayLine('Writing more…', aside: true),
            MoreVersions.ended => const SizedBox.shrink(),
          },
        ],
      ),
    ),
  );
}

/// The other words, each in its sentence with what moved in bold.
class WordRows extends StatelessWidget {
  const WordRows({super.key, required this.words, required this.onPick});
  final List<({Rewrite rewrite, String note})> words;
  final ValueChanged<Rewrite> onPick;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (:rewrite, :note) in words)
          RewriteRow(rewrite: rewrite, note: note, showChanges: true, onPick: onPick),
      ],
    ),
  );
}

/// One rewrite at prose size, so it reads as the page will. Pressed, it goes
/// in the page.
class RewriteRow extends StatelessWidget {
  const RewriteRow({super.key, required this.rewrite, required this.onPick, this.note = '', this.showChanges = false});
  final Rewrite rewrite;
  final ValueChanged<Rewrite> onPick;
  final String note;

  /// Set what differs from the page bold.
  final bool showChanges;

  @override
  Widget build(BuildContext context) {
    final style = DsStyle.prose(DsText.prose, color: showChanges ? Ds.soft : Ds.hi);
    final changed = TextStyle(color: Ds.hi, fontWeight: FontWeight.w600);
    return _Row(
      onPressed: () => onPick(rewrite),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showChanges)
            Text.rich(
              TextSpan(
                children: [
                  for (final run in wordChanges(rewrite.original, rewrite.text))
                    TextSpan(text: run.text, style: run.changed ? changed : null),
                ],
              ),
              style: style,
            )
          else
            Text(rewrite.text, style: style),
          if (note.isNotEmpty) ...[const SizedBox(height: 4), Text(note, style: DsStyle.ui(DsText.ui, color: Ds.low))],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.onPressed, required this.child});
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    builder: (context, pressed) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pressed ? Ds.veil : const Color(0x00000000),
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: child,
    ),
  );
}

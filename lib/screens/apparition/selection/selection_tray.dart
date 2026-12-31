import 'package:flutter/widgets.dart';

import '../../../ds/tokens.dart';
import '../../../inline_edit/answer.dart';
import '../../../inline_edit/inline_edit.dart';
import '../../../inline_edit/selected_text.dart';
import 'answer_rows.dart';
import 'replaced_row.dart';
import 'tray_line.dart';

/// What a selection's tool brought back, on the format bar rather than by the
/// text: by the text is where Android's handles and its cut, copy and paste
/// are. In flow, so it lifts the page's foot instead of covering it, and
/// capped, so a long answer scrolls rather than taking the page. The keyboard
/// stays as it was. Out of the way while a dictation's dock covers the bar.
class SelectionTray extends StatefulWidget {
  const SelectionTray({super.key, required this.edit, required this.onPick});
  final InlineEdit edit;
  final ValueChanged<Rewrite> onPick;

  @override
  State<SelectionTray> createState() => _SelectionTrayState();
}

class _SelectionTrayState extends State<SelectionTray> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The keyboard changes what the tray is a share of, and the page's Scaffold
  // has already taken its inset out of MediaQuery.
  @override
  void didChangeMetrics() {
    if (mounted && widget.edit.answer != null) setState(() {});
  }

  double _maxHeight(BuildContext context) {
    final view = View.of(context);
    return (view.physicalSize.height - view.viewInsets.bottom) / view.devicePixelRatio * 0.4;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.edit, widget.edit.editor]),
    builder: (context, _) {
      final edit = widget.edit;
      if (edit.editor.capturing) return const SizedBox.shrink();
      final answer = edit.answer;
      final child = answer != null
          ? _answer(answer)
          : edit.moved
          ? const TrayLine('The text changed since. Ask again.')
          : edit.undoable
          ? ReplacedRow(onUndo: edit.undo, onDismiss: edit.dismiss)
          : null;
      if (child == null) return const SizedBox.shrink();
      return Container(
        width: double.infinity,
        color: Ds.surf,
        constraints: BoxConstraints(maxHeight: _maxHeight(context)),
        child: child,
      );
    },
  );

  Widget _answer(InlineEditAnswer answer) => switch (answer) {
    Asking(:final kind) => TrayLine(switch (kind) {
      InlineEditKind.rephrase => 'Rephrasing…',
      InlineEditKind.dialogue => 'Setting the dialogue…',
      InlineEditKind.thesaurus => 'Looking for other words…',
    }, aside: true),
    Failed(:final line) => TrayLine(line),
    Versions() => VersionRows(answer: answer, onPick: widget.onPick, onMore: widget.edit.more),
    OtherWords(:final words) => WordRows(words: words, onPick: widget.onPick),
    DialogueSet(rewrite: null) => const TrayLine('The dialogue is already set right.', aside: true),
    DialogueSet(:final rewrite?) => SingleChildScrollView(
      child: RewriteRow(rewrite: rewrite, showChanges: true, onPick: widget.onPick),
    ),
  };
}

/// Hides what rests where the tray opens while it holds an answer.
class HiddenByTray extends StatelessWidget {
  const HiddenByTray({super.key, required this.edit, required this.child});
  final InlineEdit edit;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: edit,
    builder: (context, child) => Visibility(visible: edit.answer == null, child: child!),
    child: child,
  );
}

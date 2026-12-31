import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../media/note_pieces.dart';
import '../../../ui/state_screen.dart';

/// A chapter's text to read, not to write in: cut into pieces a lazy list
/// builds as they scroll in, since a chapter can run to a whole book.
class OldText extends StatefulWidget {
  const OldText(this.text, {super.key});
  final String text;

  @override
  State<OldText> createState() => _OldTextState();
}

class _OldTextState extends State<OldText> {
  late List<NotePiece> _pieces = cutNote(widget.text);

  @override
  void didUpdateWidget(OldText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _pieces = cutNote(widget.text);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.text.trim().isEmpty) return const StateScreen(message: 'Nothing was written here yet.');
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(22, 20, 22, MediaQuery.paddingOf(context).bottom + 32),
      itemCount: _pieces.length,
      itemBuilder: (context, i) => Text(
        // The break a piece ends on is the gap to the next one already.
        widget.text.substring(_pieces[i].start, _pieces[i].end).replaceFirst(RegExp(r'\n$'), ''),
        style: DsStyle.prose(const DsStep(18, 29), color: Ds.ink),
      ),
    );
  }
}

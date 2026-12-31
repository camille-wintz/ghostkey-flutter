import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import '../../../ui/surface.dart';
import '../../../veil/language/word_list.dart';

/// One word that came back: ticked to go in, its spelling open to change, what
/// it means and its note.
class WordSuggestionRow extends StatefulWidget {
  const WordSuggestionRow({super.key, required this.suggestion, required this.onKeep, required this.onWord});
  final WordSuggestion suggestion;
  final ValueChanged<bool> onKeep;
  final ValueChanged<String> onWord;

  @override
  State<WordSuggestionRow> createState() => _WordSuggestionRowState();
}

class _WordSuggestionRowState extends State<WordSuggestionRow> {
  late final _word = TextEditingController(text: widget.suggestion.word);

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.suggestion;
    return AnimatedOpacity(
      duration: DsMotion.duration,
      opacity: s.keep ? 1 : 0.55,
      child: Surface(
        padding: const EdgeInsets.fromLTRB(0, 0, 16, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              checked: s.keep,
              child: Press(
                onPressed: () => widget.onKeep(!s.keep),
                semanticLabel: 'Keep ${s.word}',
                builder: (context, pressed) => SizedBox(
                  width: DsGeom.row,
                  height: DsGeom.row,
                  child: Icon(
                    s.keep ? LucideIcons.squareCheck : LucideIcons.square,
                    size: 20,
                    color: s.keep ? Ds.accent : Ds.low,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: DsGeom.row,
                    child: Center(
                      child: TextField(
                        controller: _word,
                        onChanged: widget.onWord,
                        autocorrect: false,
                        cursorColor: Ds.accent,
                        style: DsStyle.prose(DsText.prose).copyWith(fontStyle: FontStyle.italic),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ),
                  if (s.meaning.isNotEmpty) Text(s.meaning, style: DsStyle.ui(DsText.body, color: Ds.ink)),
                  if (s.note.isNotEmpty)
                    Text(
                      s.note,
                      style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

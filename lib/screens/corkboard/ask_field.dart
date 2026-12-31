import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/dictation_join.dart';
import '../../dictation/dictation_flow.dart';
import '../../dictation/dock_height.dart';
import '../../ds/tokens.dart';
import '../../ui/field.dart';
import '../../ui/room_bar_action.dart';

/// One line for a question, typed or spoken, and the arrow that asks it. The
/// words stay until [onAsk] says they were taken.
class AskField extends StatefulWidget {
  const AskField({super.key, required this.busy, required this.onAsk});
  final bool busy;
  final Future<bool> Function(String question) onAsk;

  @override
  State<AskField> createState() => _AskFieldState();
}

class _AskFieldState extends State<AskField> {
  final _question = TextEditingController();

  /// The dock is up over the page's foot.
  bool _dictating = false;

  @override
  void dispose() {
    if (_dictating) endDictation().ignore();
    _question.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final question = _question.text.trim();
    if (question.isEmpty || widget.busy || _dictating) return;
    if (await widget.onAsk(question) && mounted) _question.clear();
  }

  Future<void> _dictate() async {
    if (_dictating || widget.busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _dictating = true);
    await dictateWords(
      context,
      text: () => mounted ? _question.text : '',
      onWords: (chunk) {
        if (!mounted) return;
        final words = joinSpoken(_question.text, chunk);
        final kept = words.length > _maxLength ? words.substring(0, _maxLength) : words;
        _question.value = TextEditingValue(
          text: kept,
          selection: TextSelection.collapsed(offset: kept.length),
        );
      },
    );
    if (mounted) setState(() => _dictating = false);
  }

  static const _maxLength = 2000;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: dictationDockHeight,
    builder: (context, dock, row) => Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 12, 12 + max(dock, MediaQuery.paddingOf(context).bottom)),
      child: row,
    ),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            label: 'Your question',
            child: GkField(
              controller: _question,
              placeholder: 'Ask the board…',
              maxLength: _maxLength,
              enabled: !widget.busy,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => unawaited(_ask()),
            ),
          ),
        ),
        const SizedBox(width: 4),
        if (widget.busy)
          SizedBox.square(
            dimension: DsGeom.row,
            child: Center(
              child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Ds.accent)),
            ),
          )
        else
          Opacity(
            opacity: _dictating ? 0.45 : 1,
            child: Row(
              children: [
                RoomBarAction(icon: LucideIcons.mic, semanticLabel: 'Dictate', onPressed: _dictate),
                RoomBarAction(icon: LucideIcons.arrowUp, semanticLabel: 'Ask', onPressed: _ask),
              ],
            ),
          ),
      ],
    ),
  );
}

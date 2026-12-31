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

/// One line for a beat, typed or spoken, and the arrow that sends it. The words
/// stay: the page is left behind when it went, and wants them when it did not.
class BeatField extends StatefulWidget {
  const BeatField({super.key, required this.onSend});
  final Future<void> Function(String beat) onSend;

  @override
  State<BeatField> createState() => _BeatFieldState();
}

class _BeatFieldState extends State<BeatField> {
  final _beat = TextEditingController();

  /// The dock is up over the page's foot.
  bool _dictating = false;

  bool _sending = false;

  static const _maxLength = 300;

  @override
  void dispose() {
    if (_dictating) endDictation().ignore();
    _beat.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final beat = _beat.text.trim();
    if (beat.isEmpty || _sending || _dictating) return;
    setState(() => _sending = true);
    try {
      await widget.onSend(beat);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _dictate() async {
    if (_dictating || _sending) return;
    FocusScope.of(context).unfocus();
    setState(() => _dictating = true);
    await dictateWords(
      context,
      text: () => mounted ? _beat.text : '',
      onWords: (chunk) {
        if (!mounted) return;
        final words = joinSpoken(_beat.text, chunk);
        final kept = words.length > _maxLength ? words.substring(0, _maxLength) : words;
        _beat.value = TextEditingValue(
          text: kept,
          selection: TextSelection.collapsed(offset: kept.length),
        );
      },
    );
    if (mounted) setState(() => _dictating = false);
  }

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
            label: 'New beat',
            child: GkField(
              controller: _beat,
              placeholder: 'Jot down a beat…',
              maxLength: _maxLength,
              enabled: !_sending,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => unawaited(_send()),
            ),
          ),
        ),
        const SizedBox(width: 4),
        if (_sending)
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
                RoomBarAction(icon: LucideIcons.arrowUp, semanticLabel: 'Send', onPressed: _send),
              ],
            ),
          ),
      ],
    ),
  );
}

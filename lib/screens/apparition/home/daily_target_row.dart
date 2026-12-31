import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ds/tokens.dart';
import '../../../rewards/providers.dart';
import '../../../server/rewards/api.dart';
import '../../../ui/field.dart';
import '../../../ui/text.dart';

/// The words a day the author aims for, set in place at the foot of the week's
/// figures. One target for the account: every book's words count towards it.
/// Saves on submit or on leaving the field; an emptied field clears the target. The server answers back through the
/// rewards read, so the field follows it.
class DailyTargetRow extends ConsumerStatefulWidget {
  const DailyTargetRow({super.key, required this.target});
  final int? target;

  @override
  ConsumerState<DailyTargetRow> createState() => _DailyTargetRowState();
}

class _DailyTargetRowState extends ConsumerState<DailyTargetRow> {
  late final TextEditingController _controller = TextEditingController(text: _text(widget.target));
  final FocusNode _focus = FocusNode();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit(_controller.text);
    });
  }

  static String _text(int? target) => target == null ? '' : '$target';

  @override
  void didUpdateWidget(DailyTargetRow old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target) _controller.text = _text(widget.target);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _commit(String raw) async {
    if (_saving) return;
    final trimmed = raw.trim();
    final next = trimmed.isEmpty ? null : int.tryParse(trimmed);
    if (trimmed.isNotEmpty && (next == null || next < 1)) {
      _controller.text = _text(widget.target);
      return;
    }
    if (next == widget.target) return;
    setState(() => _saving = true);
    try {
      await setMyDailyTarget(next);
      if (!mounted) return;
      ref.invalidate(rewardsProvider);
    } catch (e) {
      debugPrint('[rewards] daily target save failed: $e');
      if (mounted) _controller.text = _text(widget.target);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            const Eyebrow('Daily target'),
            Text('Across all your books', style: DsStyle.ui(DsText.ui, color: Ds.low)),
          ],
        ),
      ),
      SizedBox(
        width: 96,
        child: Semantics(
          label: 'Daily word target',
          child: GkField(
            controller: _controller,
            focusNode: _focus,
            placeholder: '—',
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            enabled: !_saving,
            onSubmitted: _commit,
          ),
        ),
      ),
    ],
  );
}

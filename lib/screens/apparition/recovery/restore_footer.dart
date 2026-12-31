import 'dart:async';

import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../server/errors.dart';
import '../../../ui/button.dart';
import '../../../ui/page_footer.dart';
import '../room_alert.dart';

/// The foot of a preview: what restoring does to what is there now, and the
/// button that does it. [onRestore] resolving closes the page with `true`; a
/// refusal is said, and the page stays.
class RestoreFooter extends StatefulWidget {
  const RestoreFooter({super.key, required this.note, required this.onRestore, this.failed = 'Could not restore'});

  final String note;
  final Future<void> Function() onRestore;
  final String failed;

  @override
  State<RestoreFooter> createState() => _RestoreFooterState();
}

class _RestoreFooterState extends State<RestoreFooter> {
  bool _busy = false;

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onRestore();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      unawaited(showRoomAlert(context, title: widget.failed, message: messageFor(e)));
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  // Held while it runs: leaving half way would hide whether it landed.
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: PageFooter(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.note,
            textAlign: TextAlign.center,
            style: DsStyle.ui(DsText.ui, color: Ds.mid),
          ),
          const SizedBox(height: 10),
          GkButton(label: 'Restore', onPressed: _restore, busy: _busy, wide: true, lit: true),
        ],
      ),
    ),
  );
}

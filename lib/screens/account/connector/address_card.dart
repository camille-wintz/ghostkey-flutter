import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/button.dart';
import '../../../ui/surface.dart';
import '../../../ui/text.dart';

/// The connector's address, whole, and the button that copies it.
class AddressCard extends StatefulWidget {
  const AddressCard({super.key, required this.url});
  final String url;

  @override
  State<AddressCard> createState() => _AddressCardState();
}

class _AddressCardState extends State<AddressCard> {
  Timer? _reset;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.url));
    if (!mounted) return;
    _reset?.cancel();
    setState(() => _reset = Timer(const Duration(milliseconds: 1500), () => setState(() => _reset = null)));
  }

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copied = _reset != null;
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Eyebrow('The address to paste'),
          const SizedBox(height: 8),
          SelectableText(widget.url, style: DsStyle.ui(DsText.body, color: Ds.hi)),
          const SizedBox(height: 14),
          GkButton(
            label: copied ? 'Copied' : 'Copy the address',
            wide: true,
            leading: Icon(copied ? LucideIcons.check : LucideIcons.copy, size: 14),
            onPressed: _copy,
          ),
        ],
      ),
    );
  }
}

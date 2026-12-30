import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// Where a change to the map is asked for, in the map's panel: one field with
/// its presses inside it, growing with what is written. Stop takes Send's
/// place while the conversation answers.
class MapComposer extends StatelessWidget {
  const MapComposer({
    super.key,
    required this.controller,
    required this.pasteInterceptor,
    required this.focusNode,
    required this.placeholder,
    required this.onSend,
    required this.onStop,
    required this.onAttach,
    required this.answering,
    required this.stopping,
    required this.canSend,
  });
  final TextEditingController controller;
  final TextInputFormatter pasteInterceptor;
  final FocusNode focusNode;
  final String placeholder;
  final VoidCallback onSend;
  final VoidCallback onStop;
  final VoidCallback onAttach;
  final bool answering;
  final bool stopping;
  final bool canSend;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: Ds.surf, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _Mark(icon: LucideIcons.paperclip, label: 'Attach a picture or a chapter', onPressed: onAttach),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            inputFormatters: [pasteInterceptor],
            minLines: 1,
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.sentences,
            cursorColor: Ds.accent,
            style: DsStyle.ui(const DsStep(16, 22), color: Ds.hi),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
              hintText: placeholder,
              hintMaxLines: 1,
              hintStyle: DsStyle.ui(const DsStep(16, 22), color: Ds.mid),
            ),
          ),
        ),
        const SizedBox(width: 4),
        if (answering)
          _Mark(
            icon: LucideIcons.square,
            label: stopping ? 'Stopping' : 'Stop',
            onPressed: stopping ? null : onStop,
            fill: Ds.destructive,
          )
        else
          _Mark(icon: LucideIcons.arrowUp, label: 'Send', onPressed: canSend ? onSend : null, fill: Ds.accent),
      ],
    ),
  );
}

class _Mark extends StatelessWidget {
  const _Mark({required this.icon, required this.label, required this.onPressed, this.fill});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? fill;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => AnimatedOpacity(
      duration: DsMotion.duration,
      opacity: onPressed == null ? 0.45 : (pressed ? 0.75 : 1),
      child: Container(
        width: DsGeom.row,
        height: DsGeom.row,
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 20, color: fill == null ? Ds.mid : Ds.void_),
      ),
    ),
  );
}

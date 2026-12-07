import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// The board's four verbs, in glass at the foot: a note, a picture, tidy,
/// and Ask — lit only when something is picked.
class BoardDock extends StatelessWidget {
  const BoardDock({
    super.key,
    required this.canAsk,
    required this.onNote,
    required this.onPicture,
    required this.onTidy,
    this.onAsk,
  });
  final bool canAsk;
  final VoidCallback onNote;
  final VoidCallback onPicture;
  final VoidCallback onTidy;
  final VoidCallback? onAsk;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(
        height: 68,
        color: Ds.panel.withValues(alpha: 0.72),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Tool(icon: LucideIcons.stickyNote, label: 'Note', onPressed: onNote),
            _Tool(icon: LucideIcons.image, label: 'Picture', onPressed: onPicture),
            _Tool(icon: LucideIcons.layoutDashboard, label: 'Tidy', onPressed: onTidy),
            _Tool(icon: LucideIcons.messageCircle, label: 'Ask', onPressed: onAsk, lit: canAsk),
          ],
        ),
      ),
    ),
  );
}

class _Tool extends StatelessWidget {
  const _Tool({required this.icon, required this.label, required this.onPressed, this.lit = false});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final ink = lit ? Ds.accent : (enabled ? Ds.soft : Ds.faint);
    return Press(
      onPressed: onPressed ?? () {},
      enabled: enabled,
      semanticLabel: label,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        width: 72,
        height: 56,
        decoration: BoxDecoration(
          color: lit ? Ds.veilHi : (pressed ? Ds.veil : null),
          borderRadius: BorderRadius.circular(DsGeom.radius),
          boxShadow: lit ? [BoxShadow(color: Ds.accentMix(30), blurRadius: 14)] : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: ink),
            const SizedBox(height: 4),
            Text(
              label,
              style: DsStyle.ui(const DsStep(12, 16), color: ink, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

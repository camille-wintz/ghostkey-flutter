import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../autosave/field_autosave.dart';
import '../../ds/tokens.dart';
import '../../ui/press.dart';
import 'board_screen.dart';

/// The glass bar floating over a board: back, the board's name, the Board /
/// Outline switch, and the board's menu. The name dims while a save is out.
class BoardBar extends StatelessWidget {
  const BoardBar({
    super.key,
    required this.name,
    required this.view,
    required this.status,
    required this.onBack,
    required this.onView,
    required this.onMenu,
  });
  final String name;
  final BoardView view;
  final FieldSaveStatus status;
  final VoidCallback onBack;
  final ValueChanged<BoardView> onView;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(
        height: 56,
        color: Ds.panel.withValues(alpha: 0.72),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            _Glyph(icon: LucideIcons.chevronLeft, label: 'Back', onPressed: onBack),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.prose(const DsStep(17, 22), weight: FontWeight.w500),
                  ),
                  if (status == FieldSaveStatus.failed)
                    Text('Not saved — it will try again', style: DsStyle.ui(DsText.eyebrow, color: Ds.attention)),
                ],
              ),
            ),
            _Switch(view: view, onView: onView),
            _Glyph(icon: LucideIcons.ellipsis, label: 'Board menu', onPressed: onMenu),
          ],
        ),
      ),
    ),
  );
}

class _Glyph extends StatelessWidget {
  const _Glyph({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) =>
        SizedBox(width: 44, height: 44, child: Icon(icon, size: 20, color: pressed ? Ds.hi : Ds.soft)),
  );
}

/// Board / Outline, the picked half lit.
class _Switch extends StatelessWidget {
  const _Switch({required this.view, required this.onView});
  final BoardView view;
  final ValueChanged<BoardView> onView;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(18)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (v, label) in [(BoardView.board, 'Board'), (BoardView.outline, 'Outline')])
          Press(
            onPressed: () => onView(v),
            semanticLabel: label,
            builder: (context, _) => AnimatedContainer(
              duration: DsMotion.duration,
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: v == view ? Ds.raise : null,
                borderRadius: BorderRadius.circular(DsGeom.radius),
                boxShadow: v == view ? [BoxShadow(color: Ds.accentMix(35), blurRadius: 12)] : null,
              ),
              child: Text(
                label,
                style: DsStyle.ui(DsText.ui, color: v == view ? Ds.hi : Ds.mid, weight: FontWeight.w600),
              ),
            ),
          ),
      ],
    ),
  );
}

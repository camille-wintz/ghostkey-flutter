import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/words.dart';
import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../inline_edit/selected_text.dart';
import '../../ui/dot.dart';
import '../../ui/press.dart';
import '../../veil/roster.dart' show titleCase;
import '../../veil/tone.dart';
import 'selection/selection_tool.dart';

/// The bar's height above the keyboard, safe area excluded. The page keeps
/// the caret clear of it.
const double formatBarHeight = 48;

/// Which emphasis the caret sits in, for the two buttons' lit state.
typedef FormatActive = ({bool bold, bool italic});

/// B · I — and the word count at the far end, so it is in reach while the
/// title block has stepped down out of the way. No mic and no camera: both
/// live in the + menu, and one door each is enough.
/// The page keeps this bar up whether or not the keyboard is. The active state
/// and the count arrive as listenables so a keystroke redraws two glyphs and
/// nothing else.
class FormatBar extends StatelessWidget {
  const FormatBar({
    super.key,
    required this.active,
    required this.words,
    required this.onBold,
    required this.onItalic,
    this.bottomInset = 0,
    this.name,
    this.onName,
    this.tools,
    this.onTool,
    this.toolsLocked = false,
  });

  final ValueListenable<FormatActive> active;
  final ValueListenable<int> words;
  final VoidCallback onBold;
  final VoidCallback onItalic;

  /// Safe-area padding below the tools, so the bar clears the system
  /// navigation bar when it rests at the bottom of an edge-to-edge screen.
  final double bottomInset;

  /// The known name the caret or the selection stands on, and the way to its
  /// dossier.
  final ValueListenable<BibleEntity?>? name;
  final void Function(BibleEntity entity)? onName;

  /// What the selection can be asked. While there is something, it takes the
  /// word count's place, beside the name.
  final ValueListenable<List<InlineEditKind>>? tools;
  final ValueChanged<InlineEditKind>? onTool;

  /// The plan has no such tools: they wear a padlock, and say so when pressed.
  final bool toolsLocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: formatBarHeight + bottomInset,
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottomInset),
      decoration: BoxDecoration(
        color: Ds.panel,
        border: Border(top: BorderSide(color: Ds.edge)),
      ),
      child: ValueListenableBuilder<FormatActive>(
        valueListenable: active,
        builder: (context, state, _) => Row(
          children: [
            _Tool(
              onPressed: onBold,
              on: state.bold,
              label: 'Bold',
              child: Text(
                'B',
                style: TextStyle(
                  fontFamily: DsFonts.prose,
                  fontWeight: FontWeight.w600,
                  fontSize: 17,
                  color: state.bold ? Ds.accent : Ds.mid,
                ),
              ),
            ),
            const SizedBox(width: 4),
            _Tool(
              onPressed: onItalic,
              on: state.italic,
              label: 'Italic',
              child: Text(
                'I',
                style: TextStyle(
                  fontFamily: DsFonts.prose,
                  fontStyle: FontStyle.italic,
                  fontSize: 17,
                  color: state.italic ? Ds.accent : Ds.mid,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: switch (tools) {
                final tools? => ValueListenableBuilder<List<InlineEditKind>>(
                  valueListenable: tools,
                  builder: (context, kinds, _) => kinds.isEmpty ? _nameAndCount() : _selectionTools(kinds),
                ),
                null => _nameAndCount(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _nameAndCount() => Row(
    children: [
      Expanded(
        child: _named(
          (entity) => LayoutBuilder(
            builder: (context, box) => box.maxWidth < _chipMin
                ? const SizedBox.shrink()
                : Align(
                    alignment: Alignment.centerLeft,
                    child: _NameChip(entity: entity, onPressed: () => onName?.call(entity)),
                  ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      ValueListenableBuilder<int>(
        valueListenable: words,
        builder: (context, count, _) =>
            Text('${formatWords(count)} words', style: DsStyle.ui(DsText.ui, color: Ds.mid)),
      ),
    ],
  );

  /// Scrolls sideways: a long name and two tools are wider than a small phone.
  Widget _selectionTools(List<InlineEditKind> kinds) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        _named(
          (entity) => ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: _NameChip(entity: entity, onPressed: () => onName?.call(entity)),
          ),
        ),
        for (final kind in kinds) SelectionTool(kind: kind, locked: toolsLocked, onPressed: () => onTool?.call(kind)),
      ],
    ),
  );

  Widget _named(Widget Function(BibleEntity entity) build) => switch (name) {
    final name? => ValueListenableBuilder<BibleEntity?>(
      valueListenable: name,
      builder: (context, entity, _) => entity == null ? const SizedBox.shrink() : build(entity),
    ),
    null => const SizedBox.shrink(),
  };
}

class _Tool extends StatelessWidget {
  const _Tool({required this.child, required this.onPressed, required this.label, this.on = false});
  final Widget child;
  final VoidCallback? onPressed;
  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => Opacity(
      opacity: onPressed == null ? 0.35 : 1,
      child: Container(
        width: 38,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DsGeom.radius),
          color: on
              ? Ds.accentMix(12)
              : pressed
              ? Ds.veil
              : const Color(0x00000000),
        ),
        child: child,
      ),
    ),
  );
}

/// Room for a few letters of the name. With less (a narrow phone on large
/// text) the chip stays away, and the names sheet is the way in.
const double _chipMin = 88;

/// A name from the world bible, lit by its kind, that opens its dossier. The
/// whole height of the bar takes the press.
class _NameChip extends StatelessWidget {
  const _NameChip({required this.entity, required this.onPressed});
  final BibleEntity entity;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final name = titleCase(entity.name);
    return Press(
      onPressed: onPressed,
      semanticLabel: 'Open $name',
      builder: (context, pressed) => SizedBox(
        height: formatBarHeight,
        child: Center(
          widthFactor: 1,
          child: Container(
            height: 32,
            padding: const EdgeInsets.only(left: 12, right: 8),
            decoration: BoxDecoration(
              color: pressed ? Ds.veilHi : Ds.veil,
              borderRadius: BorderRadius.circular(DsGeom.radius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Dot(color: typeTone(entity.type), size: 6),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.ui(DsText.ui, color: Ds.hi),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(LucideIcons.chevronRight, size: 14, color: Ds.low),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

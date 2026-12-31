import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/words.dart';
import '../../ds/tokens.dart';
import '../../ui/press.dart';
import '../../ui/room_back_button.dart';

// The save tick and the empty slot that balances it.
const double _markSize = 12;
const double _markSlot = 17;

// The air under the block at full size.
const double _blockFoot = 18;

/// The chapter's name, how long it is, and the way back to the list.
///
/// The title is the serif voice at display size — the one place in the room
/// where the app speaks like a book about the book. It is not the manuscript
/// face: the page below is Spectral, and a title in the page's own face would
/// read as the first line of the prose.
///
/// The chapter list is the page under this one (Cleo, 2026-09-24): the room
/// opens on it and a chapter is pushed on top, so the corner's chevron is the
/// way back to it. The title used to unfold the list as a panel over the
/// chapter; it is only the name now, held to one line.
///
/// The opposite corner is the open chapter's own menu — rename, delete — the
/// same one a held row in the list opens. It is the back chevron's size, which
/// keeps the title centred on the SCREEN rather than in the space the chevron
/// left over.
///
/// The save state is a tick beside the word count and nothing else. A word
/// count that has just moved and no tick beside it *is* the unsaved state, so
/// the mark only has to appear — it never has to say "Saving…" at the writer.
///
/// The block does not scroll — it is the fixed head of the page, and only the
/// prose moves under it — so it steps down instead, on one timed transition
/// between two sizes rather than a size interpolated against the finger.
///
/// It also carries the status bar's inset, and it is the only thing in the
/// room that does: the app draws edge to edge, and this is the topmost thing
/// on the page. A `SafeArea` above it would leave a black strip under the
/// clock; padding it means the block's own fill runs up behind the bar and
/// the chapter's name starts below it.
///
/// The count and the tick come in as listenables and redraw on their own:
/// this block is above the page's field and must not rebuild per keystroke.
class TitleBlock extends StatefulWidget {
  const TitleBlock({
    super.key,
    required this.title,
    required this.words,
    required this.saved,
    required this.collapsed,
    required this.onBack,
    required this.onMenu,
    this.scenes = 0,
    this.onScenes,
    this.backLabel = 'Back to the chapters',
  });

  final String title;
  final ValueListenable<int> words;
  final ValueListenable<bool> saved;

  /// The reader is into the text, so the chrome steps out of the way.
  final ValueListenable<bool> collapsed;
  final VoidCallback onBack;

  /// Rename or delete the open chapter.
  final VoidCallback onMenu;

  /// How many scenes the chapter is in, when more than one: the count under
  /// the title then opens their list.
  final int scenes;
  final VoidCallback? onScenes;
  final String backLabel;

  @override
  State<TitleBlock> createState() => _TitleBlockState();
}

class _TitleBlockState extends State<TitleBlock> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.collapsed,
      builder: (context, collapsed, _) {
        return TweenAnimationBuilder<double>(
          tween: Tween(end: collapsed ? 1 : 0),
          duration: DsMotion.screenIn,
          curve: Curves.easeOutCubic,
          builder: (context, step, _) {
            double lerp(double a, double b) => a + (b - a) * step;
            final fontSize = lerp(30, 20);
            final lineHeight = lerp(38, DsGeom.row);
            // The count row with the air above it: 8 + the eyebrow's 14px line.
            // With scenes the row is a button, so it takes the air under it too:
            // the same picture, tall enough for a thumb.
            final opens = widget.scenes > 1;
            final countRow = 8 + 14.0 + (opens ? _blockFoot : 0);
            final countHeight = lerp(countRow, 0);
            return Container(
              padding: EdgeInsets.fromLTRB(
                8,
                MediaQuery.paddingOf(context).top + lerp(12, 6),
                8,
                lerp(opens ? 0 : _blockFoot, 0),
              ),
              decoration: BoxDecoration(
                color: Ds.void_,
                border: Border(bottom: BorderSide(color: collapsed ? Ds.edge : const Color(0x00000000))),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RoomBackButton(onPressed: widget.onBack, semanticLabel: widget.backLabel),
                  Expanded(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          child: Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: DsFonts.prose,
                              fontWeight: FontWeight.w600,
                              fontSize: fontSize,
                              height: lineHeight / fontSize,
                              color: Ds.hi,
                              leadingDistribution: TextLeadingDistribution.even,
                            ),
                          ),
                        ),
                        // The tick keeps a slot of its own, matched by an empty
                        // one on the left: the count is centred on the screen
                        // either way, so it does not step sideways when a save
                        // lands. Height as well as opacity: fading alone would
                        // leave the gap it used to fill.
                        ClipRect(
                          child: SizedBox(
                            height: countHeight,
                            child: Opacity(
                              opacity: 1 - step,
                              child: OverflowBox(
                                minHeight: countRow,
                                maxHeight: countRow,
                                alignment: Alignment.topCenter,
                                child: _CountRow(
                                  words: widget.words,
                                  saved: widget.saved,
                                  scenes: opens ? widget.scenes : 0,
                                  onScenes: collapsed ? null : widget.onScenes,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Press(
                    onPressed: widget.onMenu,
                    semanticLabel: 'Chapter options',
                    builder: (context, pressed) => Container(
                      width: DsGeom.row,
                      height: DsGeom.row,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: pressed ? Ds.veil : const Color(0x00000000),
                        borderRadius: BorderRadius.circular(DsGeom.radius),
                      ),
                      child: Icon(LucideIcons.ellipsisVertical, size: 20, color: Ds.mid),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.words, required this.saved, required this.scenes, required this.onScenes});
  final ValueListenable<int> words;
  final ValueListenable<bool> saved;
  final int scenes;
  final VoidCallback? onScenes;

  @override
  Widget build(BuildContext context) => scenes == 0
      ? Padding(padding: const EdgeInsets.only(top: 8), child: _row(null))
      : Press(
          onPressed: onScenes,
          semanticLabel: 'Scenes of this chapter',
          builder: (context, pressed) => Container(
            // An opaque box, so the whole row takes the press.
            color: const Color(0x00000000),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 8),
            child: _row(
              Text('$scenes SCENES', maxLines: 1, style: DsStyle.eyebrow(color: pressed ? Ds.accent300 : Ds.accent)),
            ),
          ),
        );

  Widget _row(Widget? scenes) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const SizedBox(width: _markSlot),
      ValueListenableBuilder<int>(
        valueListenable: words,
        builder: (context, count, _) => Text('${formatWords(count)} WORDS', maxLines: 1, style: DsStyle.eyebrow()),
      ),
      if (scenes != null) ...[const SizedBox(width: 8), scenes],
      SizedBox(
        width: _markSlot,
        child: ValueListenableBuilder<bool>(
          valueListenable: saved,
          builder: (context, isSaved, _) => isSaved
              ? Align(
                  alignment: Alignment.centerRight,
                  child: Semantics(
                    label: 'saved',
                    child: Icon(LucideIcons.check, size: _markSize, color: Ds.low),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
    ],
  );
}

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../ds/tokens.dart';
import '../../../../server/dto/wisp.dart';

/// A note asked for: which one, and the asking — so asking for the same note
/// twice scrolls back to it.
typedef NoteCall = ({int index, int ask});

/// One page of the book: every passage a note is pinned to underlined, the
/// picked one lit. A passage opens its note.
class MarginPage extends StatefulWidget {
  const MarginPage({
    super.key,
    required this.page,
    required this.notes,
    required this.active,
    required this.call,
    required this.onPick,
  });
  final BookPage page;

  /// This page's notes, with their place in the whole list.
  final List<(int, MarginNote)> notes;
  final int? active;

  /// The note to bring into view; null when the page was only turned to, and
  /// so opens at its top.
  final NoteCall? call;
  final ValueChanged<int> onPick;

  @override
  State<MarginPage> createState() => _MarginPageState();
}

class _MarginPageState extends State<MarginPage> {
  static const double _indent = 24;

  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _blocks = {};
  final Map<int, TapGestureRecognizer> _taps = {};

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(MarginPage old) {
    super.didUpdateWidget(old);
    if (old.call != widget.call) _reveal();
  }

  @override
  void dispose() {
    for (final tap in _taps.values) {
      tap.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  bool _indented(int i) => i > 0 && !widget.page.blocks[i].continued;

  /// Brings the passage asked for into view, by its own lines: a paragraph can
  /// be taller than the screen. One already in sight stays where it is.
  void _reveal() {
    final call = widget.call;
    if (call == null) return;
    final at = widget.notes.where((n) => n.$1 == call.index).firstOrNull?.$2.at;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final position = _scroll.position;
      var target = 0.0;
      if (at != null) {
        final text = _blocks[at.block]?.currentContext?.findRenderObject();
        if (text is! RenderParagraph) return;
        final shift = _indented(at.block) ? 1 : 0;
        final boxes = text.getBoxesForSelection(
          TextSelection(baseOffset: at.from + shift, extentOffset: at.to + shift),
        );
        if (boxes.isEmpty) return;
        final rect = boxes.map((b) => b.toRect()).reduce((a, b) => a.expandToInclude(b));
        final viewport = RenderAbstractViewport.of(text);
        final top = viewport.getOffsetToReveal(text, 0, rect: rect).offset;
        final bottom = viewport.getOffsetToReveal(text, 1, rect: rect).offset;
        if (position.pixels <= top && position.pixels >= bottom) return;
        target = (top - position.viewportDimension * 0.2).clamp(position.minScrollExtent, position.maxScrollExtent);
      }
      if (MediaQuery.disableAnimationsOf(context)) return _scroll.jumpTo(target);
      _scroll.animateTo(target, duration: DsMotion.screenIn, curve: Curves.easeOut);
    });
  }

  TapGestureRecognizer _tap(int index) =>
      _taps.putIfAbsent(index, TapGestureRecognizer.new)..onTap = () => widget.onPick(index);

  @override
  Widget build(BuildContext context) {
    final body = TextStyle(
      fontFamily: DsFonts.manuscript,
      fontSize: DsText.prose.size,
      height: DsText.prose.height,
      color: Ds.ink,
      leadingDistribution: TextLeadingDistribution.even,
    );
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, block) in widget.page.blocks.indexed)
            switch (block.kind) {
              PageBlockKind.sceneBreak => Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: ExcludeSemantics(
                  child: Text('* * *', textAlign: TextAlign.center, style: body.copyWith(color: Ds.low)),
                ),
              ),
              PageBlockKind.heading => Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 20),
                child: Semantics(
                  header: true,
                  child: Text(
                    block.text,
                    textAlign: TextAlign.center,
                    style: body.copyWith(fontSize: DsText.title.size, height: DsText.title.height, color: Ds.hi),
                  ),
                ),
              ),
              PageBlockKind.paragraph => Text.rich(
                key: _blocks.putIfAbsent(i, GlobalKey.new),
                TextSpan(
                  style: body,
                  children: [
                    if (_indented(i)) const WidgetSpan(child: SizedBox(width: _indent)),
                    ..._marked(i, block.text),
                  ],
                ),
              ),
            },
        ],
      ),
    );
  }

  /// A block's text cut around its passages. One that overlaps the passage
  /// before it is left unmarked; its note is still reached with the arrows.
  List<InlineSpan> _marked(int block, String text) {
    final marks = [
      for (final (index, note) in widget.notes)
        if (note.at case final at? when at.block == block) (index: index, from: at.from, to: at.to),
    ];
    // The picked passage is placed first, so an overlap never hides it.
    marks.sort((a, b) {
      if (a.index == widget.active) return -1;
      if (b.index == widget.active) return 1;
      return a.from.compareTo(b.from);
    });
    final kept = <({int index, int from, int to})>[];
    for (final m in marks) {
      if (m.from < 0 || m.to > text.length || m.to <= m.from) continue;
      if (kept.every((k) => m.to <= k.from || m.from >= k.to)) kept.add(m);
    }
    kept.sort((a, b) => a.from.compareTo(b.from));

    final spans = <InlineSpan>[];
    var at = 0;
    for (final m in kept) {
      if (m.from > at) spans.add(TextSpan(text: text.substring(at, m.from)));
      final lit = m.index == widget.active;
      spans.add(
        TextSpan(
          text: text.substring(m.from, m.to),
          recognizer: _tap(m.index),
          style: lit
              ? TextStyle(color: Ds.hi, backgroundColor: Ds.accentMix(26))
              : TextStyle(
                  decoration: TextDecoration.underline,
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationColor: Ds.accentMix(70),
                ),
        ),
      );
      at = m.to;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return spans;
  }
}

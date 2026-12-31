import 'package:flutter/material.dart';

import '../../../../core/chapter_title.dart';
import '../../../../ds/tokens.dart';
import '../../../../server/dto/wisp.dart';
import '../../../../ui/text.dart';
import '../../../../wisp/page_turner.dart';
import 'margin_note_panel.dart';
import 'margin_page.dart';
import 'step_arrow.dart';

/// The book open at one page, an editor's notes under it. Pages turn with a
/// swipe or the arrows over the page; the notes step one at a time with their
/// own, turning to whichever page each is on.
class MarginReader extends StatefulWidget {
  const MarginReader({super.key, required this.book, required this.hidden, required this.onReadAll});

  /// Has at least one page.
  final MarginBook book;

  /// Notes a preview held back.
  final int hidden;
  final VoidCallback onReadAll;

  @override
  State<MarginReader> createState() => _MarginReaderState();
}

class _MarginReaderState extends State<MarginReader> {
  final PageController _pages = PageController();
  late PageTurner _turner = PageTurner.open(widget.book);
  NoteCall? _call;

  @override
  void didUpdateWidget(MarginReader old) {
    super.didUpdateWidget(old);
    if (old.book == widget.book) return;
    // Read again: the same page of it, if it still has one.
    final page = _turner.page.clamp(0, widget.book.pages.length - 1);
    _turner = PageTurner.open(widget.book).toPage(page);
    _call = null;
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _toNote(int index) {
    setState(() {
      _turner = _turner.toNote(index);
      _call = (index: index, ask: (_call?.ask ?? 0) + 1);
    });
    _show(_turner.page);
  }

  void _toPage(int page) {
    _turned(page);
    _show(page);
  }

  void _turned(int page) {
    if (page == _turner.page) return;
    setState(() {
      _turner = _turner.toPage(page);
      _call = null;
    });
  }

  /// Slides to the next page over and jumps to one further off: a slide past
  /// pages would report each of them as turned to.
  void _show(int page) {
    final from = _pages.page ?? 0;
    if ((page - from).abs() > 1 || MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else if (page != from) {
      _pages.animateToPage(page, duration: DsMotion.screenIn, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final prev = _turner.prevPage;
    final next = _turner.nextPage;
    return LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                StepArrow(forward: false, label: 'Previous page', onPressed: prev == null ? null : () => _toPage(prev)),
                Expanded(
                  child: UiText(
                    '${chapterLabel(book.pages[_turner.page].chapter)} · Page ${_turner.page + 1} of ${book.pages.length}',
                    step: DsText.ui,
                    color: Ds.mid,
                    align: TextAlign.center,
                    maxLines: 1,
                  ),
                ),
                StepArrow(forward: true, label: 'Next page', onPressed: next == null ? null : () => _toPage(next)),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              onPageChanged: _turned,
              itemCount: book.pages.length,
              itemBuilder: (context, i) => MarginPage(
                page: book.pages[i],
                notes: [
                  for (final (index, note) in book.notes.indexed)
                    if (note.page == i) (index, note),
                ],
                active: i == _turner.page ? _turner.active : null,
                call: i == _turner.page ? _call : null,
                onPick: _toNote,
              ),
            ),
          ),
          // One height whatever the note, so the page never moves under it.
          SizedBox(
            height: (box.maxHeight * 0.36).clamp(120.0, 300.0),
            child: MarginNotePanel(
              turner: _turner,
              hidden: widget.hidden,
              onNote: _toNote,
              onReadAll: widget.onReadAll,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../mara/series_plot.dart';
import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../../../ui/button.dart';
import '../../../ui/page_notice.dart';
import '../../../ui/room_bar_action.dart';
import '../../../ui/surface.dart';
import '../../../ui/text.dart';

/// "In what order do the books go?" — the desk's `SeriesBookOrder`. Moved here
/// without a write, then saved to the series itself, once and only when it
/// changed, on the way on: the plot lays its books out in the stored order.
class SeriesBookOrder extends ConsumerStatefulWidget {
  const SeriesBookOrder({super.key, required this.seriesId, required this.onDone});
  final String seriesId;
  final VoidCallback onDone;

  @override
  ConsumerState<SeriesBookOrder> createState() => _SeriesBookOrderState();
}

class _SeriesBookOrderState extends ConsumerState<SeriesBookOrder> {
  /// The author's arrangement; null until they move a book.
  List<SeriesBook>? _moved;
  bool _saving = false;
  String? _error;

  void _move(List<SeriesBook> books, int from, int to) => setState(() {
    final next = [...books];
    next.insert(to, next.removeAt(from));
    _moved = next;
  });

  Future<void> _confirm(List<SeriesBook> stored) async {
    final ids = [for (final book in _moved ?? stored) book.id];
    if (ids.join() == [for (final book in stored) book.id].join()) return widget.onDone();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(orderSeriesBooksProvider)(widget.seriesId, ids);
      if (!mounted) return;
      ref.invalidate(seriesBooksProvider(widget.seriesId));
      widget.onDone();
    } catch (e) {
      if (mounted) setState(() => _error = "The order wasn't saved. ${messageFor(e)}");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final read = ref.watch(seriesBooksProvider(widget.seriesId));
    final stored = read.value;
    if (stored == null) {
      return read.hasError
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageNotice("The books wouldn't load. ${messageFor(read.error)}", error: true),
                GkButton(
                  wide: true,
                  variant: ButtonVariant.outline,
                  label: 'Try again',
                  onPressed: () => ref.invalidate(seriesBooksProvider(widget.seriesId)),
                ),
              ],
            )
          : Padding(
              padding: const EdgeInsets.all(8),
              child: UiText('Looking at your series…', color: Ds.mid),
            );
    }
    final books = _moved ?? stored;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, book) in books.indexed)
          Padding(
            key: ValueKey(book.id),
            padding: const EdgeInsets.only(bottom: 6),
            child: Surface(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('${i + 1}', style: DsStyle.prose(DsText.prose, color: Ds.faint)),
                  ),
                  Expanded(child: UiText(book.title, color: Ds.ink, maxLines: 2)),
                  _arrow(
                    shown: i > 0,
                    icon: LucideIcons.arrowUp,
                    label: 'Move ${book.title} earlier',
                    onPressed: () => _move(books, i, i - 1),
                  ),
                  _arrow(
                    shown: i < books.length - 1,
                    icon: LucideIcons.arrowDown,
                    label: 'Move ${book.title} later',
                    onPressed: () => _move(books, i, i + 1),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        GkButton(wide: true, label: 'This is the order', busy: _saving, onPressed: () => _confirm(stored)),
        if (_error case final error?) ...[const SizedBox(height: 12), PageNotice(error, error: true)],
      ],
    );
  }

  /// Keeps its place when there is nowhere to go, so the rows line up.
  Widget _arrow({
    required bool shown,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) => shown
      ? RoomBarAction(icon: icon, semanticLabel: label, onPressed: onPressed)
      : const SizedBox(width: DsGeom.row, height: DsGeom.row);
}

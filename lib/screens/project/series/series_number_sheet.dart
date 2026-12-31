import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ds/tokens.dart';
import '../../../mara/series_plot.dart';
import '../../../series/moves.dart';
import '../../../series/series_writes.dart';
import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';
import 'series_row.dart';

/// Which book of its series this one is: the books in reading order, and a tap
/// on a place puts this one there.
Future<void> showSeriesNumberSheet(BuildContext context, {required String projectId, required String seriesId}) =>
    showGkSheet<void>(
      context,
      header: SheetHeader(eyebrow: 'Number in the series', onClose: () => Navigator.of(context).maybePop()),
      builder: (_) => SeriesNumberSheet(projectId: projectId, seriesId: seriesId),
    );

class SeriesNumberSheet extends ConsumerStatefulWidget {
  const SeriesNumberSheet({super.key, required this.projectId, required this.seriesId});
  final String projectId;
  final String seriesId;

  @override
  ConsumerState<SeriesNumberSheet> createState() => _SeriesNumberSheetState();
}

class _SeriesNumberSheetState extends ConsumerState<SeriesNumberSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _place(List<SeriesBook> books, int to) async {
    if (_busy) return;
    if (books[to].id == widget.projectId) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final ids = movedTo([for (final b in books) b.id], widget.projectId, to);
      await orderBooks(container, widget.projectId, widget.seriesId, ids);
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('[series] the number did not change: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = messageFor(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final books = ref.watch(seriesBooksProvider(widget.seriesId)).value ?? const <SeriesBook>[];
    return PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: UiText(
                'Pick a place for this book. The others keep their order and are renumbered around it.',
                step: DsText.ui,
                color: Ds.low,
              ),
            ),
            for (final (i, book) in books.indexed)
              SeriesRow(
                mark: Text('${i + 1}', style: DsStyle.ui(DsText.body, color: Ds.accent)),
                name: book.title,
                label: 'Book ${i + 1}: ${book.title}',
                here: book.id == widget.projectId,
                onPressed: _busy ? null : () => _place(books, i),
              ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: UiText(error, step: DsText.ui, color: Ds.destructive),
              ),
          ],
        ),
      ),
    );
  }
}

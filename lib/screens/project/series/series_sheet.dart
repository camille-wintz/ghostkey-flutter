import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../series/moves.dart';
import '../../../series/series_writes.dart';
import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../../../server/providers.dart';
import '../../../ui/button.dart';
import '../../../ui/field.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';
import 'series_row.dart';

/// Move the book into a series, start one, or take it out. A pick is answered
/// with what the move does to the world bible before anything is written; the
/// sheet stays up while the move runs.
Future<void> showSeriesSheet(BuildContext context, String projectId) => showGkSheet<void>(
  context,
  maxHeightFraction: 0.86,
  header: SheetHeader(eyebrow: 'Series', onClose: () => Navigator.of(context).maybePop()),
  builder: (_) => SeriesSheet(projectId: projectId),
);

class SeriesSheet extends ConsumerStatefulWidget {
  const SeriesSheet({super.key, required this.projectId});
  final String projectId;

  @override
  ConsumerState<SeriesSheet> createState() => _SeriesSheetState();
}

class _SeriesSheetState extends ConsumerState<SeriesSheet> {
  final _query = TextEditingController();
  SeriesMove? _pending;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // The consequences depend on how many books stay behind, so the counts
    // are read again each time the sheet opens.
    Future.microtask(() {
      if (mounted) ref.invalidate(seriesByIdProvider);
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final move = _pending;
    if (move == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      switch (move) {
        case OutOfSeries():
          await takeBookOutOfSeries(container, widget.projectId);
        case IntoSeries(:final series):
          await moveBookToSeries(container, widget.projectId, series.id);
        case StartSeries(:final name):
          final made = await container.read(seriesWritesProvider).start(name);
          // Made: a move that fails now is tried again into this one.
          _pending = IntoSeries(made);
          await moveBookToSeries(container, widget.projectId, made.id);
      }
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('[series] the book did not move: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = messageFor(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(projectProvider(widget.projectId)).value?.project;
    final read = ref.watch(seriesByIdProvider);
    final all = read.value;
    final current = all?[project?.seriesId];
    final pending = _pending;

    final Widget body;
    if (pending != null && project != null) {
      body = _confirmation(describeMove(pending, book: project.displayTitle, current: current));
    } else if (read.hasError && !read.isLoading) {
      body = Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UiText(messageFor(read.error!), color: Ds.mid),
            const SizedBox(height: 16),
            GkButton(
              label: 'Try Again',
              variant: ButtonVariant.outline,
              wide: true,
              onPressed: () => ref.invalidate(seriesByIdProvider),
            ),
          ],
        ),
      );
    } else if (all == null || read.isLoading || project == null) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          heightFactor: 1,
          child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Ds.accent)),
        ),
      );
    } else {
      body = _picker(seriesMoves(all.values.toList(), _query.text, current), project.seriesId);
    }
    return PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(child: body),
    );
  }

  Widget _picker(List<SeriesMove> moves, String seriesId) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: GkField(
            controller: _query,
            placeholder: 'Find a series or name a new one',
            maxLength: 200,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (moves.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: UiText('Type a name to start a series.', step: DsText.ui, color: Ds.low),
          ),
        for (final move in moves) _row(move, seriesId),
      ],
    ),
  );

  Widget _row(SeriesMove move, String seriesId) {
    void ask() {
      FocusScope.of(context).unfocus();
      setState(() {
        _error = null;
        _pending = move;
      });
    }

    switch (move) {
      case OutOfSeries():
        return SeriesRow(
          mark: Icon(LucideIcons.bookOpen, size: 17, color: Ds.accent),
          name: 'Take it out of the series',
          onPressed: ask,
        );
      case StartSeries(:final name):
        return SeriesRow(
          mark: Icon(LucideIcons.plus, size: 17, color: Ds.accent),
          name: 'Start $name',
          onPressed: ask,
        );
      case IntoSeries(:final Series series):
        final here = series.id == seriesId;
        return SeriesRow(
          mark: here ? Icon(LucideIcons.check, size: 17, color: Ds.accent) : null,
          name: series.name,
          detail: series.bookCount == 1 ? '1 book' : '${series.bookCount} books',
          here: here,
          onPressed: here ? () => Navigator.of(context).pop() : ask,
        );
    }
  }

  Widget _confirmation(({String title, String message, String action}) ask) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(ask.title, style: DsStyle.prose(DsText.title, weight: FontWeight.w600)),
        const SizedBox(height: 10),
        Text(ask.message, style: DsStyle.ui(DsText.body, color: Ds.mid)),
        if (_error case final error?) ...[
          const SizedBox(height: 12),
          UiText(error, step: DsText.ui, color: Ds.destructive),
        ],
        const SizedBox(height: 20),
        GkButton(label: ask.action, wide: true, busy: _busy, onPressed: _confirm),
        const SizedBox(height: 10),
        GkButton(
          label: 'Cancel',
          variant: ButtonVariant.outline,
          wide: true,
          disabled: _busy,
          onPressed: () => setState(() {
            _pending = null;
            _error = null;
          }),
        ),
      ],
    ),
  );
}

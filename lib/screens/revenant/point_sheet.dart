import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../server/dto/timelines.dart';
import '../../timelines/point_draft.dart';
import '../../timelines/point_writes.dart';
import '../../timelines/providers.dart';
import '../../ui/confirm_sheet.dart';
import '../../ui/sheet.dart';
import 'point_form.dart';

/// One event, opened to read and change: its name, when it happens, how much
/// it weighs, its notes and the other timelines it is on, over why that time
/// when it was worked out and the chapter that tells it. Each field saves as
/// it is left; closing saves what is left, and a save that fails keeps the
/// sheet, and everything typed in it, open.
Future<void> showPointSheet(
  BuildContext context, {
  required String seriesId,
  required TimelinePoint point,
  required List<Timeline> timelines,
  required Map<String, int> chapterNumber,
}) {
  final home = timelines.where((t) => t.id == point.timelineId).firstOrNull;
  return showGkSheet<void>(
    context,
    maxHeightFraction: 0.92,
    // The close button asks the route, as the scrim and the drag do, so the
    // sheet can save first.
    header: SheetHeader(
      eyebrow: home?.name ?? 'Timeline',
      onClose: () => Navigator.of(context).maybePop(),
    ),
    builder: (context) =>
        _PointEditor(seriesId: seriesId, point: point, timelines: timelines, chapterNumber: chapterNumber),
  );
}

class _PointEditor extends ConsumerStatefulWidget {
  const _PointEditor({
    required this.seriesId,
    required this.point,
    required this.timelines,
    required this.chapterNumber,
  });

  final String seriesId;
  final TimelinePoint point;
  final List<Timeline> timelines;
  final Map<String, int> chapterNumber;

  @override
  ConsumerState<_PointEditor> createState() => _PointEditorState();
}

class _PointEditorState extends ConsumerState<_PointEditor> {
  late final PointWrites _writes = ref.read(pointWritesProvider(widget.seriesId));
  late final PointDraft _draft = PointDraft(widget.point, update: _writes.update, date: _writes.date);

  /// A way out is being taken: the last save, or the delete.
  bool _leaving = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_leaving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _leaving = true);
    final saved = await _draft.save(withDate: true);
    if (!mounted) return;
    if (saved) return Navigator.of(context).pop();
    setState(() => _leaving = false);
  }

  Future<void> _remove() async {
    final point = _draft.stored;
    final name = point.bare ? 'Chapter “${point.chapter?.title ?? ''}”' : '“${point.title}”';
    final from = point.alsoOn.isEmpty ? 'its timeline' : 'every timeline it is on';
    final yes = await showConfirmSheet(
      context,
      eyebrow: 'Event',
      title: 'Take it off the timelines?',
      message: "$name comes off $from. The book isn't changed.",
      confirmLabel: 'Take it off',
      destructive: true,
    );
    if (!yes || !mounted) return;
    setState(() => _leaving = true);
    try {
      await _writes.remove(point);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('[revenant] the event was not taken off: $e');
      if (!mounted) return;
      _draft.fail(e);
      setState(() => _leaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _leave();
    },
    child: PointForm(
      draft: _draft,
      timelines: ref.watch(timelinesProvider(widget.seriesId)).value ?? widget.timelines,
      chapterNumber: widget.chapterNumber,
      leaving: _leaving,
      onDone: _leave,
      onRemove: _remove,
      onDiscard: () => Navigator.of(context).pop(),
    ),
  );
}

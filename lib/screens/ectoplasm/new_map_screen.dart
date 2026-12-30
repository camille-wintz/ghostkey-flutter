import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/room_title_bar.dart';
import '../../ectoplasm/new_map.dart';
import 'map_making_wait.dart';
import 'map_screen.dart';
import 'new_map_start.dart';
import 'sketch_review.dart';

/// A new map, before it exists: what it is of, then the two ways in — a
/// photo of the author's sketch (looked over first) or the book. The map
/// opens in place of this page once it is made.
class NewMapScreen extends ConsumerStatefulWidget {
  const NewMapScreen({super.key, required this.projectId});
  final String projectId;

  @override
  ConsumerState<NewMapScreen> createState() => _NewMapScreenState();
}

class _NewMapScreenState extends ConsumerState<NewMapScreen> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _open(MapDetail map) => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => MapScreen(
        projectId: widget.projectId,
        summary: MapSummary(id: map.id, name: map.name, updatedAt: DateTime.now().toUtc().toIso8601String()),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(newMapProvider(widget.projectId));
    ref.listen(newMapProvider(widget.projectId).select((s) => s.made), (_, made) {
      if (made != null) _open(made);
    });
    final notifier = ref.read(newMapProvider(widget.projectId).notifier);
    final name = _name.text.trim();

    if (flow.phase == NewMapPhase.start) {
      return NewMapStart(
        projectId: widget.projectId,
        name: _name,
        failure: flow.failure,
        flow: notifier,
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    final Widget body = switch (flow.phase) {
      NewMapPhase.review => SketchReview(
        check: flow.check!,
        photo: flow.photo!,
        onDraw: (keep, wheres, changes) => notifier.drawSketch(name, keep: keep, wheres: wheres, changes: changes),
      ),
      _ => MapMakingWait(phase: flow.phase, from: flow.from, photo: flow.photo, projectId: widget.projectId),
    };

    return PopScope(
      canPop: flow.phase != NewMapPhase.review,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) notifier.leaveReview();
      },
      child: Scaffold(
        backgroundColor: Ds.void_,
        body: SafeArea(
          child: Column(
            children: [
              RoomTitleBar(
                title: name.isEmpty ? 'New map' : name,
                backLabel: 'Back',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../ui/job_running.dart';
import '../../ui/text.dart';
import '../../ectoplasm/maps.dart';
import '../../ectoplasm/new_map.dart';

/// A new map on its way: the sketch (when there is one) ringed by the work
/// going round it, a line on what is happening, and how long it takes. The
/// desk's busy states on its new-map page, word for word.
class MapMakingWait extends ConsumerWidget {
  const MapMakingWait({
    super.key,
    required this.phase,
    required this.from,
    required this.photo,
    required this.projectId,
  });
  final NewMapPhase phase;
  final NewMapFrom from;
  final Uint8List? photo;
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = phase == NewMapPhase.places ? ref.watch(placeIndexRunProvider(projectId)).progress : null;
    final (title, line) = switch ((phase, from)) {
      (NewMapPhase.places, _) => (
        'Finding the places in your book…',
        jobProgressLine(
          progress,
          'Every town, river and road your chapters name, and what they say about where it lies.',
        ),
      ),
      (NewMapPhase.checking, _) => (
        'Looking over your sketch…',
        'Turning it the right way up and finding what it leaves out.',
      ),
      (_, NewMapFrom.book) => (
        'Checking what your book leaves open…',
        "If the chapters leave the geography unclear, you're asked before anything is drawn. If not, it's drawn in a minute or two.",
      ),
      _ => ('Drawing your sketch as a map…', 'A minute or two. It opens here as soon as it\'s drawn.'),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
      children: [
        Center(child: _Ring(photo: photo)),
        const SizedBox(height: 36),
        BrandTitle(title, align: TextAlign.center),
        const SizedBox(height: 12),
        Text(
          line,
          textAlign: TextAlign.center,
          style: DsStyle.prose(DsText.prose, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.photo});
  final Uint8List? photo;

  static const _size = 200.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _size,
    height: _size,
    child: Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Ds.accentMix(22), blurRadius: 60, spreadRadius: 10)],
          ),
        ),
        if (photo case final photo?)
          ClipOval(
            child: Opacity(opacity: 0.8, child: Image.memory(photo, fit: BoxFit.cover, gaplessPlayback: true)),
          ),
        CircularProgressIndicator(strokeWidth: 3, color: Ds.accent, backgroundColor: Ds.accentMix(18)),
      ],
    ),
  );
}

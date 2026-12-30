import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../ectoplasm/maps.dart';
import '../../rooms/rooms.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../ui/state_screen.dart';
import '../project/project_root.dart';
import '../project/room_entering.dart';
import 'map_screen.dart';
import 'maps_list.dart';
import 'new_map_screen.dart';
import 'uncharted.dart';

/// Ectoplasm: the series' drawn maps, who is where on them and the trips
/// across them. Veil leads here too, and back from it is Veil.
class EctoplasmScreen extends StatelessWidget {
  const EctoplasmScreen({super.key});
  static const route = '/ectoplasm';

  @override
  Widget build(BuildContext context) =>
      Entered(room: roomFor(RoomKey.ectoplasm), builder: (context) => const _EctoplasmRoom());
}

class _EctoplasmRoom extends ConsumerWidget {
  const _EctoplasmRoom();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final room = roomFor(RoomKey.ectoplasm);
    void back() => Navigator.of(context).pop();

    final gate = ref.watch(capabilityProvider(room.capability));
    if (!gate.granted) {
      final plan = gate.requiredPlan != null ? planName(gate.requiredPlan!) : 'a higher plan';
      return Scaffold(
        backgroundColor: Ds.void_,
        body: StateScreen(message: '${room.title} is part of $plan.', actionLabel: 'Back to project', onAction: back),
      );
    }

    final title = ref.watch(projectProvider(projectId)).value?.project.displayTitle ?? 'Your book';
    final maps = ref.watch(mapsProvider(projectId));
    void push(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    void make() => push(NewMapScreen(projectId: projectId));

    return Scaffold(
      backgroundColor: Ds.void_,
      body: switch (maps) {
        AsyncValue(:final value?) when value.isEmpty => Uncharted(title: title, onMake: make, onBack: back),
        AsyncValue(:final value?) => MapsList(
          projectId: projectId,
          title: title,
          maps: value,
          onOpen: (map) => push(MapScreen(projectId: projectId, summary: map)),
          onMake: make,
          onBack: back,
        ),
        AsyncError(:final error) => StateScreen(
          message: 'Could not load the maps.',
          detail: messageFor(error),
          actionLabel: 'Try Again',
          onAction: () => ref.invalidate(mapsProvider(projectId)),
          secondaryActionLabel: 'Back to the book',
          onSecondaryAction: back,
        ),
        _ => const StateScreen(spinner: true, message: 'Looking for maps…'),
      },
    );
  }
}

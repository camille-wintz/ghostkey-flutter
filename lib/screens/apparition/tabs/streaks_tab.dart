import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ds/tokens.dart';
import '../../../server/providers.dart';
import '../../../ui/room_title_bar.dart';
import '../../project/project_root.dart';
import '../home/apparition_home.dart';

/// The Streaks page: the room's home on its own — where you left off with the
/// latest cat, then the week's words.
class StreaksTab extends ConsumerWidget {
  const StreaksTab({super.key, required this.onBack, required this.onOpen});
  final VoidCallback onBack;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.watch(projectProvider(ProjectScope.of(context))).value?.project.displayTitle ?? 'Project';
    return ColoredBox(
      color: Ds.void_,
      child: Column(
        children: [
          RoomTitleBar(title: title, onBack: onBack),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              child: ApparitionHome(onOpen: onOpen),
            ),
          ),
        ],
      ),
    );
  }
}

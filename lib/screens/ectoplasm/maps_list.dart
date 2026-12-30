import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/button.dart';
import '../../ui/room_back_button.dart';
import 'map_door.dart';

/// The series' maps: the one last changed first and lit, the others under it
/// as pictures of their own, and the door to a new one at the foot.
class MapsList extends StatelessWidget {
  const MapsList({
    super.key,
    required this.projectId,
    required this.title,
    required this.maps,
    required this.onOpen,
    required this.onMake,
    required this.onBack,
  });
  final String projectId;

  /// The book's.
  final String title;
  final List<MapSummary> maps;
  final ValueChanged<MapSummary> onOpen;
  final VoidCallback onMake;
  final VoidCallback onBack;

  static const _gap = 14.0;
  static const _door = 210.0;

  @override
  Widget build(BuildContext context) {
    final sorted = newestFirst(maps);
    Widget door(MapSummary map, {bool lead = false}) =>
        MapDoor(key: ValueKey(map.id), projectId: projectId, summary: map, lead: lead, onOpen: () => onOpen(map));
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 16, 0),
            child: Row(
              children: [
                RoomBackButton(onPressed: onBack, semanticLabel: 'Back to the book'),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.ui(const DsStep(14, 20), color: Ds.mid, weight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => ListView(
                // Room for the lead's light on every side.
                padding: const EdgeInsets.fromLTRB(16, _gap, 16, _gap),
                children: [
                  Semantics(header: true, child: Text('Maps', style: DsStyle.prose(const DsStep(32, 38)))),
                  const SizedBox(height: _gap),
                  SizedBox(height: _door, child: door(sorted.first, lead: true)),
                  for (final map in sorted.skip(1)) ...[
                    const SizedBox(height: _gap),
                    SizedBox(
                      // A second map alone takes what the page has left.
                      height: sorted.length == 2 ? (box.maxHeight - 4 * _gap - 38 - _door).clamp(_door, 460.0) : _door,
                      child: door(map),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: GkButton(
              label: 'New map',
              variant: ButtonVariant.outline,
              wide: true,
              leading: const Icon(LucideIcons.plus, size: 16),
              onPressed: onMake,
            ),
          ),
        ],
      ),
    );
  }
}

/// The map changed last first: the one the author was in.
List<MapSummary> newestFirst(List<MapSummary> maps) => [...maps]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

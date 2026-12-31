import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/media.dart';
import 'document_row.dart';
import 'folder_tile.dart';

String seriesNoteTitle(MediaItem item) => item.title.trim().isEmpty ? 'Untitled' : item.title;

/// The notes every book of the series shares, in a panel under the series'
/// name that folds like a folder of chapters. A listing carries no length for
/// them, so none is shown.
class SeriesNotesPanel extends StatefulWidget {
  const SeriesNotesPanel({
    super.key,
    required this.name,
    required this.items,
    required this.forceOpen,
    required this.onOpen,
  });
  final String name;
  final List<MediaItem> items;

  /// A search shows what it found, folded or not.
  final bool forceOpen;
  final ValueChanged<MediaItem> onOpen;

  @override
  State<SeriesNotesPanel> createState() => _SeriesNotesPanelState();
}

class _SeriesNotesPanelState extends State<SeriesNotesPanel> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final open = _open || widget.forceOpen;
    return DecoratedBox(
      decoration: BoxDecoration(color: Ds.panel, borderRadius: BorderRadius.circular(DsGeom.radius)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FolderTile(
            icon: LucideIcons.libraryBig,
            name: widget.name,
            reading: 'Notes shared by the series',
            open: open,
            onToggle: widget.forceOpen ? null : () => setState(() => _open = !_open),
          ),
          if (open)
            for (final item in widget.items)
              DocumentRow(
                key: ValueKey('s-${item.id}'),
                title: seriesNoteTitle(item),
                lead: iconLead(LucideIcons.stickyNote),
                active: false,
                onTap: () => widget.onOpen(item),
              ),
        ],
      ),
    );
  }
}

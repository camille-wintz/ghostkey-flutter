import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import 'nav_extents.dart';

/// The foot of an open folder: a new chapter, last in it.
class FolderEndTile extends StatelessWidget {
  const FolderEndTile({super.key, required this.folder, required this.onAdd});
  final String folder;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final label = 'New chapter in $folder';
    return Press(
      onPressed: onAdd,
      semanticLabel: label,
      builder: (context, pressed) {
        final ink = pressed ? Ds.accent200 : Ds.accent;
        return Container(
          height: folderEndHeight,
          color: Ds.accentMix(0),
          padding: const EdgeInsets.fromLTRB(navRowInset, 0, navRowInset, 4),
          child: Row(
            children: [
              SizedBox(
                width: navLeadWidth,
                child: Align(alignment: Alignment.centerLeft, child: Icon(LucideIcons.plus, size: 18, color: ink)),
              ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.ui(DsText.ui, color: ink, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

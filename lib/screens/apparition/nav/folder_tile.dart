import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/add_button.dart';
import '../../../ui/press.dart';
import 'nav_extents.dart';

/// A folder's heading in the chapter list, read as a part of the book: its
/// name in the display face and an italic count beside it. Tap to fold or
/// unfold; its own + adds a chapter last in it. It holds a slot others step
/// past during a drag, but a hold on it lifts nothing.
class FolderTile extends StatelessWidget {
  const FolderTile({
    super.key,
    required this.name,
    required this.size,
    required this.open,
    required this.onToggle,
    this.onAdd,
  });
  final String name;

  /// Pages in the folder, chapters and elements alike.
  final int size;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Semantics(
    expanded: open,
    child: Press(
      onPressed: onToggle,
      semanticLabel: '$name, $size ${size == 1 ? 'chapter' : 'chapters'}',
      builder: (context, pressed) => Container(
        height: folderRowHeight,
        padding: EdgeInsets.only(left: 18, right: onAdd == null ? 20 : 13, top: 6),
        color: pressed ? Ds.veil : const Color(0x00000000),
        child: Row(
          children: [
            Icon(open ? LucideIcons.chevronDown : LucideIcons.chevronRight, size: 14, color: Ds.mid),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.prose(const DsStep(17, 26), color: Ds.hi, weight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$size ${size == 1 ? 'chapter' : 'chapters'}',
              style: DsStyle.prose(const DsStep(14, 18), color: Ds.low).copyWith(fontStyle: FontStyle.italic),
            ),
            const Spacer(),
            if (onAdd != null) AddButton(semanticLabel: 'New chapter in $name', onPressed: onAdd!),
          ],
        ),
      ),
    ),
  );
}

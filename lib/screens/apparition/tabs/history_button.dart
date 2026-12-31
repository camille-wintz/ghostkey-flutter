import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/menu_sheet.dart';
import '../../../ui/press.dart';
import '../drafts/drafts_screen.dart';
import '../nav/chapter_nav_state.dart';
import '../recovery/book_versions_screen.dart';
import '../recovery/deleted_chapters_screen.dart';

enum _Door { drafts, versions, deleted }

/// The book's other selves, in a sheet: its drafts, its kept versions and its
/// deleted chapters. A single chapter's earlier versions are in
/// its own menu.
class HistoryButton extends StatelessWidget {
  const HistoryButton({super.key, required this.state});
  final ChapterNavState state;

  Future<void> _open(BuildContext context) async {
    final door = await showMenuSheet<_Door>(
      context,
      title: 'History',
      entries: const [
        MenuEntry(icon: LucideIcons.layers2, label: 'Drafts', value: _Door.drafts),
        MenuEntry(icon: LucideIcons.history, label: 'Book versions', value: _Door.versions),
        MenuEntry(icon: LucideIcons.archiveRestore, label: 'Deleted chapters', value: _Door.deleted),
      ],
    );
    if (door == null || !context.mounted) return;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => switch (door) {
            _Door.drafts => DraftsScreen(state: state),
            _Door.versions => BookVersionsScreen(state: state),
            _Door.deleted => DeletedChaptersScreen(state: state),
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Press(
    onPressed: () => _open(context),
    semanticLabel: 'History',
    builder: (context, pressed) => SizedBox(
      height: DsGeom.row,
      child: Center(
        child: AnimatedContainer(
          duration: DsMotion.duration,
          height: DsGeom.ctl,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: pressed ? Ds.raise : Ds.veilHi,
            borderRadius: BorderRadius.circular(DsGeom.radius),
          ),
          child: Row(
            spacing: 8,
            children: [
              Icon(LucideIcons.history, size: 16, color: Ds.soft),
              Text(
                'History',
                style: DsStyle.ui(DsText.ui, color: Ds.soft, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

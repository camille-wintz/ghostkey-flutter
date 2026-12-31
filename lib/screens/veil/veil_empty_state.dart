import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import '../../ui/text.dart';
import 'veil_nightscape.dart';

/// Veil before anything has been filed from a book long enough to analyze (a
/// shorter one opens on its kinds): the room's one screen, the desktop's
/// `BibleEmptyState` in a phone's width. Whole-screen rather than a card,
/// because an empty state framed inside an empty page reads as a page that
/// failed to load.
///
/// One door where the desk has three: a bible is imported here from the shelf,
/// as a new book, and into a book already open only on the desk, so the copy
/// says where; an entry by hand is in the room's menu.
class VeilEmptyState extends StatelessWidget {
  const VeilEmptyState({super.key, required this.running, required this.onGenerate});

  final bool running;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final padding = EdgeInsets.fromLTRB(20, 32, 20, 40 + MediaQuery.paddingOf(context).bottom);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight - padding.vertical),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Eyebrow('World bible', semibold: false),
              const SizedBox(height: 12),
              const BrandTitle('Worldbuilding'),
              const SizedBox(height: 14),
              Text(
                'The characters, places and lore your book keeps track of. Let Ghostkey find them in the '
                'manuscript, or write them in yourself. A bible you already keep can start a new book '
                'from your shelf, or join this one on the desktop.',
                style: DsStyle.ui(DsText.body, color: Ds.mid),
              ),
              const SizedBox(height: 32),
              Container(height: 1, color: Ds.edge),
              const SizedBox(height: 32),
              const VeilNightscape(),
              const SizedBox(height: 32),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [GkButton(label: 'Analyze your world', onPressed: onGenerate, busy: running)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

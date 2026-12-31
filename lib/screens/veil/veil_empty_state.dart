import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import '../../ui/text.dart';
import 'veil_nightscape.dart';

/// Veil before anything has been filed: the room's one screen, the desktop's
/// `BibleEmptyState` in a phone's width. Whole-screen rather than a card,
/// because an empty state framed inside an empty page reads as a page that
/// failed to load.
///
/// Two doors where the desk has three: a bible is imported here from the
/// shelf, as a new book, and into a book already open only on the desk, so the
/// copy says where. One door into the cast, never both: a book with chapters is
/// analyzed, and only a book with none is offered an entry by hand.
class VeilEmptyState extends StatelessWidget {
  const VeilEmptyState({
    super.key,
    required this.hasChapters,
    required this.running,
    required this.onGenerate,
    required this.onAdd,
  });

  /// False when the book has no chapters yet — there is nothing to read.
  final bool hasChapters;
  final bool running;
  final VoidCallback onGenerate;
  final VoidCallback onAdd;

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
                children: [
                  if (hasChapters)
                    GkButton(label: 'Analyze your world', onPressed: onGenerate, busy: running)
                  else
                    GkButton(label: 'Add character', onPressed: onAdd),
                ],
              ),
              if (!hasChapters) ...[
                const SizedBox(height: 14),
                Text(
                  'Analyzing needs a chapter first — the bible is read from what you have written.',
                  style: DsStyle.ui(DsText.ui, color: Ds.low),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

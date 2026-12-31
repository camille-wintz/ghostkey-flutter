import 'package:flutter/material.dart';

import '../../../core/text_search.dart';
import 'home_header.dart';
import 'left_off.dart';
import 'manuscript_band.dart';
import 'snippets_shelf.dart';
import 'week_panel.dart';
import 'words_section.dart';

/// Opens a chapter by filename, on a passage of it when one is named.
typedef OpenChapter = void Function(String filename, {PassageTarget? landAt});

/// What the writing room opens on: the desk's landing (`ChapterBoard`) in one
/// column — the book's name, the chapter last edited as one big card, the
/// words as glowing columns, the newest cat over the week's figures, the lines
/// kept from the page, and the manuscript's standing.
///
/// From 2026-10-08 the phone showed only the card, a small cat and the week's
/// columns; since 2026-12-30 (Cleo) it carries everything the desk does.
class ApparitionHome extends StatelessWidget {
  const ApparitionHome({super.key, required this.onOpen});
  final OpenChapter onOpen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HomeHeader(),
        const SizedBox(height: 28),
        LeftOff(onOpen: onOpen),
        const SizedBox(height: 40),
        const WordsSection(),
        const SizedBox(height: 20),
        const WeekPanel(),
        SnippetsShelf(onOpen: onOpen),
        const SizedBox(height: 40),
        const ManuscriptBand(),
      ],
    ),
  );
}

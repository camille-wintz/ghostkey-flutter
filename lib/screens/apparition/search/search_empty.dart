import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../search/book_search.dart';

/// Before the first search: what each mode finds, as the desk says it.
class SearchEmpty extends StatelessWidget {
  const SearchEmpty({super.key, required this.mode});
  final SearchMode mode;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(40, 64, 40, 0),
    child: Column(
      children: [
        Icon(mode == SearchMode.exact ? LucideIcons.search : LucideIcons.sparkles, size: 22, color: Ds.faint),
        const SizedBox(height: 14),
        Text(
          mode == SearchMode.exact
              ? 'Search the whole book. Exact finds the words you type in every chapter and note.'
              : 'Meaning finds the passages closest to what you describe — a moment, a theme, a beat — even when none of your words appear in them.',
          textAlign: TextAlign.center,
          style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    ),
  );
}

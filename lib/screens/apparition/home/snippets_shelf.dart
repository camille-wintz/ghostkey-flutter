import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/projects.dart';
import '../../../server/providers.dart';
import '../../../snippets/placed_snippet.dart';
import '../../../ui/press.dart';
import '../../project/project_root.dart';
import '../providers.dart';
import 'apparition_home.dart';
import 'home_section.dart';
import 'snippet_lead.dart';
import 'snippet_row.dart';
import 'snippets_screen.dart';
import 'soft_line.dart';

/// How many older snippets stand under the newest.
const int _older = 3;

/// The lines the author kept from the page: the newest one large, a few older
/// ones under it, and the door to all of them.
///
/// Not drawn at all until there is one — an empty shelf on the book of an
/// author who never bookmarks is clutter beside the words they came to write.
class SnippetsShelf extends ConsumerWidget {
  const SnippetsShelf({super.key, required this.onOpen});
  final OpenChapter onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final project = ref.watch(projectProvider(projectId)).value;
    final snippets = ref.watch(snippetsProvider(projectId)).value;
    if (project == null || snippets == null) return const SizedBox.shrink();
    final placed = placeSnippets(snippets, chaptersInTree(project.chapters));
    if (placed.isEmpty) return const SizedBox.shrink();
    void open(PlacedSnippet p) => onOpen(p.chapter.filename, landAt: (quote: p.snippet.quote, offset: null));

    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: HomeSection(
        eyebrow: 'Snippets',
        lead: SoftLine(
          placed.length == 1 ? '1 line you kept from the page.' : '${placed.length} lines you kept from the page.',
        ),
        action: placed.length <= _older + 1
            ? null
            : Press(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProjectScope(
                      projectId: projectId,
                      child: SnippetsScreen(onOpen: open),
                    ),
                  ),
                ),
                semanticLabel: 'All snippets',
                builder: (context, pressed) => ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 13, 0, 3),
                    child: Text(
                      'All snippets',
                      style: DsStyle.ui(DsText.ui, color: pressed ? Ds.accent200 : Ds.accent, weight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            SnippetLead(placed: placed.first, onOpen: () => open(placed.first)),
            for (final p in placed.skip(1).take(_older)) SnippetRow(placed: p, onOpen: () => open(p)),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ds/tokens.dart';
import '../../../core/text_search.dart';
import '../../../search/book_search.dart';
import '../../../server/providers.dart';
import '../../../ui/room_title_bar.dart';
import '../../project/project_root.dart';
import 'search_empty.dart';
import 'search_field.dart';
import 'search_group_head.dart';
import 'search_hit_row.dart';
import 'search_mode_switch.dart';
import 'search_status.dart';

/// The Search page: the whole book, by its words (Exact) or by what a passage
/// is about (Meaning) — the desk's GlobalSearch. A passage opens its chapter
/// scrolled to it, the words selected.
///
/// [search] lives with the room, so the query and its answer are still here
/// after a chapter opened from them is closed.
class SearchTab extends ConsumerStatefulWidget {
  const SearchTab({super.key, required this.search, required this.onBack, required this.onOpen});
  final BookSearch search;
  final VoidCallback onBack;

  /// Open a document by filename, landed on the passage.
  final void Function(String filename, PassageTarget at) onOpen;

  @override
  ConsumerState<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends ConsumerState<SearchTab> {
  late final TextEditingController _query = TextEditingController(text: widget.search.ranQuery);

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _run(String query) {
    final data = ref.read(projectProvider(ProjectScope.of(context))).value;
    if (data != null) widget.search.run(query, data);
  }

  void _clear() {
    _query.clear();
    widget.search.clear();
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(projectProvider(ProjectScope.of(context))).value;
    final title = project?.project.displayTitle ?? 'Project';
    return ColoredBox(
      color: Ds.void_,
      child: Column(
        children: [
          RoomTitleBar(title: title, onBack: widget.onBack),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.search,
              builder: (context, _) {
                final search = widget.search;
                final exact = search.mode == SearchMode.exact;
                return CustomScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SearchField(
                              controller: _query,
                              hint: exact ? 'Find in chapters and notes' : 'Describe a moment, theme or beat',
                              onSubmit: _run,
                              onClear: _clear,
                            ),
                            const SizedBox(height: 10),
                            SearchModeSwitch(mode: search.mode, onChange: (mode) => search.setMode(mode, project)),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(child: SearchStatus(search: search)),
                    if (search.ranQuery.isEmpty && !search.running)
                      SliverToBoxAdapter(child: SearchEmpty(mode: search.mode)),
                    for (final group in search.groups) ...[
                      SliverToBoxAdapter(
                        child: SearchGroupHead(group: group, showCount: exact),
                      ),
                      SliverList.builder(
                        itemCount: group.hits.length,
                        itemBuilder: (context, i) => SearchHitRow(
                          hit: group.hits[i],
                          onOpen: () => widget.onOpen(group.filename, group.hits[i].target),
                        ),
                      ),
                    ],
                    SliverToBoxAdapter(child: SizedBox(height: 32 + MediaQuery.paddingOf(context).bottom)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

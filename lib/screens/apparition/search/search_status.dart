import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../search/book_search.dart';
import '../../../server/errors.dart';

/// One line under the switch: what the results on screen answer.
class SearchStatus extends StatelessWidget {
  const SearchStatus({super.key, required this.search});
  final BookSearch search;

  String? get _text {
    final error = search.error;
    if (search.running) {
      return search.mode == SearchMode.meaning
          ? 'Reading for meaning… the first search after edits takes longer.'
          : 'Searching every chapter and note…';
    }
    if (error != null) return messageFor(error);
    if (search.ranQuery.isEmpty) return null;
    final docs = search.groups.length;
    if (docs == 0) return 'Nothing found for “${search.ranQuery}”.';
    final where = '$docs ${docs == 1 ? 'place' : 'places'}';
    return search.mode == SearchMode.meaning
        ? '${search.total} ${search.total == 1 ? 'passage' : 'passages'} in $where, closest first'
        : '${search.total} ${search.total == 1 ? 'match' : 'matches'} in $where';
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Text(text, style: DsStyle.ui(DsText.ui, color: search.error != null ? Ds.destructive : Ds.low)),
    );
  }
}

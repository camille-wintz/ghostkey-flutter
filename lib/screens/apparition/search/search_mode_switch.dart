import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../search/book_search.dart';
import '../../veil/veil_type_tab.dart';

/// Exact / Meaning — the desk's search mode toggle, as Veil's segment switch.
class SearchModeSwitch extends StatelessWidget {
  const SearchModeSwitch({super.key, required this.mode, required this.onChange});
  final SearchMode mode;
  final ValueChanged<SearchMode> onChange;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(color: Ds.panel, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Row(
      children: [
        for (final (value, label) in const [(SearchMode.exact, 'Exact'), (SearchMode.meaning, 'Meaning')])
          Expanded(
            child: VeilTypeTab(label: label, active: value == mode, empty: false, onTap: () => onChange(value)),
          ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';

/// The query, run on the keyboard's search key. A filled surface rather than
/// an outlined box: the page around it is the only frame it needs.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSubmit,
    required this.onClear,
  });
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Container(
    height: DsGeom.row,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(color: Ds.surf, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Row(
      children: [
        Icon(LucideIcons.search, size: 16, color: Ds.low),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            onSubmitted: onSubmit,
            autocorrect: false,
            textInputAction: TextInputAction.search,
            cursorColor: Ds.accent,
            style: DsStyle.ui(DsText.body, color: Ds.hi),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: hint,
              hintStyle: DsStyle.ui(DsText.body, color: Ds.low),
            ),
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : Press(
                  onPressed: onClear,
                  semanticLabel: 'Clear search',
                  hitSlop: 10,
                  builder: (context, pressed) => Icon(LucideIcons.x, size: 15, color: Ds.mid),
                ),
        ),
      ],
    ),
  );
}

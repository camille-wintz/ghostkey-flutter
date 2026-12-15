import 'package:flutter/material.dart';

import '../../ui/text.dart';

/// One band of the entity page: an eyebrow, an optional action at the right,
/// then the content. A band that speaks for itself (the photo album) goes
/// untitled, with [label] for a screen reader. No hairline — the space between
/// bands separates them.
class VeilSection extends StatelessWidget {
  const VeilSection({super.key, this.title, this.label, required this.child, this.trailing});
  final String? title;
  final String? label;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final band = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null || trailing != null) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: title == null ? const SizedBox.shrink() : Eyebrow(title)),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
        ],
        child,
      ],
    );
    return title == null && label != null ? Semantics(label: label, container: true, child: band) : band;
  }
}

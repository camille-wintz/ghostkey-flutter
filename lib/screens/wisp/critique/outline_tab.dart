import 'package:flutter/material.dart';

import '../reverse_outline_page.dart';
import 'tab_head.dart';

/// The reverse outline as a tab: the room's head over the page it always was.
class OutlineTab extends StatelessWidget {
  const OutlineTab({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TabHead(
        eyebrow: 'Wisp · Reverse outline',
        title: 'Your book, read back',
        line: 'The manuscript as it stands, at the length you need.',
      ),
      Expanded(child: ReverseOutlinePage()),
    ],
  );
}

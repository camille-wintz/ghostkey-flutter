import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/room_back_button.dart';
import '../home/apparition_home.dart';
import '../home/home_moon.dart';
import '../nav/chapter_nav_state.dart';
import 'history_button.dart';

/// The Streaks page: the room's home on its own, under a slow moon. No title
/// bar — the book's name is the page's own first line, and large — only the
/// way back, and across from it the book's history.
class StreaksTab extends StatelessWidget {
  const StreaksTab({super.key, required this.state, required this.onBack, required this.onOpen});
  final ChapterNavState state;
  final VoidCallback onBack;
  final OpenChapter onOpen;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Ds.void_,
    child: Stack(
      children: [
        const Positioned.fill(child: HomeMoon()),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RoomBackButton(onPressed: onBack, semanticLabel: 'Back to the book'),
                  HistoryButton(state: state),
                ],
              ),
            ),
            Expanded(
              // The page goes out under the back button rather than being cut
              // off: there is no bar here to be cut by.
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: const [Color(0x00000000), Color(0xFF000000)],
                  stops: [0, 20 / bounds.height],
                ).createShader(bounds),
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(top: 12, bottom: MediaQuery.paddingOf(context).bottom),
                  child: ApparitionHome(onOpen: onOpen),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/balanced_text.dart';
import '../../ui/room_subtitle.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/scene.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import 'hourglass_scene.dart';

/// The room with no timeline yet, the whole screen: its picture behind the
/// title, a way to start one by hand, and Find, which reads the book for them.
class FindLanding extends StatefulWidget {
  const FindLanding({
    super.key,
    required this.book,
    required this.find,
    required this.readable,
    required this.onNew,
    required this.onBack,
    this.status,
  });
  final String? book;
  final Widget find;

  /// How a run is going, or why it stopped.
  final Widget? status;

  /// False while the book is too short for Find to read.
  final bool readable;
  final VoidCallback onNew;
  final VoidCallback onBack;

  @override
  State<FindLanding> createState() => _FindLandingState();
}

class _FindLandingState extends State<FindLanding> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        Positioned(top: 0, left: 0, right: 0, child: HourglassScene(scroll: _scroll)),
        Padding(
          padding: EdgeInsets.only(top: inset.top),
          child: Column(
            children: [
              RoomTitleBar(
                title: 'Timelines',
                subtitle: widget.book == null ? null : RoomSubtitle(widget.book!, color: Ds.soft),
                overArt: true,
                onBack: widget.onBack,
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    controller: _scroll,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(16, Scene.spaceIn(context) + 12, 16, 20),
                            child: const _Words(),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(24, 0, 24, 20 + inset.bottom),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _byHand(),
                                const SizedBox(height: 8),
                                widget.find,
                                ?widget.status,
                                if (!widget.readable) ...[
                                  const SizedBox(height: 8),
                                  UiText(
                                    'Find timelines reads the whole book, so it opens at 500 words.',
                                    step: DsText.ui,
                                    color: Ds.low,
                                    align: TextAlign.center,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _byHand() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Surface(
      onPressed: widget.onNew,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Icon(LucideIcons.plus, size: 20, color: Ds.accent),
          const SizedBox(width: 12),
          Expanded(child: UiText('Start one by hand', color: Ds.hi, weight: FontWeight.w500)),
        ],
      ),
    ),
  );
}

class _Words extends StatelessWidget {
  const _Words();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(
        header: true,
        // One line on a narrow phone too.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Nothing has happened yet', style: DsStyle.prose(const DsStep(30, 38))),
        ),
      ),
      const SizedBox(height: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: BalancedText(
          'Put your story on one calendar and see every thread at once.',
          style: DsStyle.ui(DsText.body, color: Ds.mid),
        ),
      ),
    ],
  );
}

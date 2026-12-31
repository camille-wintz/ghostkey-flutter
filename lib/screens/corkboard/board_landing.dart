import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/balanced_text.dart';
import '../../ui/room_bar_action.dart';
import '../../ui/room_subtitle.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/scene.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import 'ask_field.dart';
import 'owl_scene.dart';

/// Ouija Board with no boards yet, the whole screen: its picture behind the
/// title, a board to start or a subject to research, and a line at the foot to
/// ask it anything.
class BoardLanding extends StatefulWidget {
  const BoardLanding({
    super.key,
    required this.book,
    required this.onResearch,
    required this.onNewBoard,
    required this.onBack,
    required this.onAsk,
  });
  final String? book;
  final VoidCallback onResearch;
  final VoidCallback onNewBoard;
  final VoidCallback onBack;
  final Future<bool> Function(String question) onAsk;

  @override
  State<BoardLanding> createState() => _BoardLandingState();
}

class _BoardLandingState extends State<BoardLanding> {
  final ScrollController _scroll = ScrollController();

  /// A conversation is being opened.
  bool _asking = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<bool> _open(Future<bool> Function() ask) async {
    if (_asking) return false;
    setState(() => _asking = true);
    try {
      return await ask();
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(top: 0, left: 0, right: 0, child: OwlScene(scroll: _scroll)),
        Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: Column(
            children: [
              RoomTitleBar(
                title: 'Ouija Board',
                subtitle: widget.book == null ? null : RoomSubtitle(widget.book!),
                overArt: true,
                onBack: widget.onBack,
                trailing: RoomBarAction(
                  icon: LucideIcons.layoutGrid,
                  semanticLabel: 'New board',
                  onPressed: widget.onNewBoard,
                ),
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
                            padding: EdgeInsets.fromLTRB(16, Scene.spaceIn(context) + 12, 16, 16),
                            child: const _Words(),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _way(LucideIcons.plus, 'Start a board from scratch', widget.onNewBoard),
                                _way(LucideIcons.search, 'Research a subject', widget.onResearch),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              AskField(busy: _asking, onAsk: (question) => _open(() => widget.onAsk(question))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _way(IconData icon, String label, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Surface(
      onPressed: onPressed,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Ds.accent),
          const SizedBox(width: 12),
          Expanded(
            child: UiText(label, color: Ds.hi, weight: FontWeight.w500),
          ),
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
        child: Text('The board is listening', textAlign: TextAlign.center, style: DsStyle.prose(const DsStep(30, 38))),
      ),
      const SizedBox(height: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: BalancedText(
          'Ask what your story needs to know. It reads your book, your sources and the web.',
          style: DsStyle.ui(DsText.body, color: Ds.mid),
        ),
      ),
    ],
  );
}

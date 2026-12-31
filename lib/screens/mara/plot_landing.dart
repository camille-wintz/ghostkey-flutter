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
import 'beat_field.dart';
import 'mare_scene.dart';

/// Mara with no plot yet, the whole screen: her picture behind the title, a
/// beat sheet, the draft read for its beats, a talk or the whole series to start
/// from, and a line at the foot for the first beat that comes to mind,
/// which opens interactive plotting.
class PlotLanding extends StatefulWidget {
  const PlotLanding({
    super.key,
    required this.book,
    required this.findLabel,
    required this.onFind,
    required this.seriesLabel,
    required this.onSeries,
    required this.onBeatSheet,
    required this.onTalk,
    required this.onBoards,
    required this.onBack,
    required this.onBeat,
    this.status = const [],
  });
  final String? book;

  /// What Find is called now: it is also the way back to what it found.
  final String findLabel;

  /// Null while Find is running, or the book is too short for it.
  final VoidCallback? onFind;

  final String seriesLabel;
  final VoidCallback? onSeries;
  final VoidCallback onBeatSheet;
  final VoidCallback onTalk;
  final VoidCallback onBoards;
  final VoidCallback onBack;

  /// Opens interactive plotting on the beat; done when it could not, or the
  /// author is back.
  final Future<void> Function(String beat) onBeat;

  /// How a run is going, or why something stopped.
  final List<Widget> status;

  @override
  State<PlotLanding> createState() => _PlotLandingState();
}

class _PlotLandingState extends State<PlotLanding> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(top: 0, left: 0, right: 0, child: MareScene(scroll: _scroll)),
      Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: Column(
          children: [
            RoomTitleBar(
              title: 'Mara',
              subtitle: widget.book == null ? null : RoomSubtitle(widget.book!),
              overArt: true,
              onBack: widget.onBack,
              trailing: RoomBarAction(
                icon: LucideIcons.layoutDashboard,
                semanticLabel: 'All boards',
                onPressed: widget.onBoards,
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
                              _way(LucideIcons.workflow, 'Start from a beat sheet', widget.onBeatSheet),
                              _way(LucideIcons.bookOpen, widget.findLabel, widget.onFind),
                              _way(LucideIcons.messageCircle, 'Talk it out in PhantomMemory', widget.onTalk),
                              _way(LucideIcons.library, widget.seriesLabel, widget.onSeries),
                              ...widget.status,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            BeatField(onSend: widget.onBeat),
          ],
        ),
      ),
    ],
  );

  Widget _way(IconData icon, String label, VoidCallback? onPressed) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Opacity(
      opacity: onPressed == null ? 0.45 : 1,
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
        child: Text(
          'Let’s untangle this plot',
          textAlign: TextAlign.center,
          style: DsStyle.prose(const DsStep(30, 38)),
        ),
      ),
      const SizedBox(height: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: BalancedText(
          'Start with a scene, an ending, or a what-if. The order can come later.',
          style: DsStyle.ui(DsText.body, color: Ds.mid),
        ),
      ),
    ],
  );
}

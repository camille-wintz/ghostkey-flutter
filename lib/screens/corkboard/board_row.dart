import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';
import '../mara/chapters/status_dot.dart';

/// One board, or one research waiting, in the room's list: a dot in its
/// colour, the name, a soft line under it. Parted from its neighbours by the
/// veil step, never a line.
class BoardRow extends StatefulWidget {
  const BoardRow({
    super.key,
    required this.title,
    required this.detail,
    required this.tone,
    required this.onOpen,
    this.pulse = false,
  });
  final String title;
  final String detail;
  final Color tone;
  final VoidCallback onOpen;

  /// Breathes: something is working.
  final bool pulse;

  @override
  State<BoardRow> createState() => _BoardRowState();
}

class _BoardRowState extends State<BoardRow> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
    lowerBound: 0.45,
  );

  @override
  void initState() {
    super.initState();
    if (widget.pulse && !WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations) {
      _breath.repeat(reverse: true);
    } else {
      _breath.value = 1;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Press(
    onPressed: widget.onOpen,
    semanticLabel: widget.title,
    builder: (context, pressed) => Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: pressed ? Ds.veilHi : Ds.veil,
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Row(
        children: [
          FadeTransition(opacity: _breath, child: StatusDot(widget.tone)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.ui(DsText.ui, color: Ds.low),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(LucideIcons.chevronRight, size: 16, color: Ds.low),
        ],
      ),
    ),
  );
}

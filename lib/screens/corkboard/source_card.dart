import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../corkboard/source_words.dart';
import '../../ds/tokens.dart';
import '../../server/dto/corkboard.dart';
import '../../ui/press.dart';

/// One source: its title, what kind of place it is, why it is worth it, and
/// the tick that keeps it. A dropped source fades; tapping the card reads it.
class SourceCard extends StatelessWidget {
  const SourceCard({
    super.key,
    required this.source,
    required this.kept,
    required this.onToggle,
    required this.onRead,
    this.reason,
  });
  final ResearchSource source;
  final bool kept;
  final VoidCallback onToggle;
  final VoidCallback onRead;

  /// Why the researcher left it out, for one it did.
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final gist = reason?.isNotEmpty == true ? reason! : source.whyRelevant;
    return AnimatedOpacity(
      duration: DsMotion.duration,
      opacity: kept ? 1 : 0.55,
      child: Press(
        onPressed: onRead,
        semanticLabel: 'Read ${source.title}',
        builder: (context, pressed) => Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          decoration: BoxDecoration(
            color: kept ? (pressed ? Ds.veilHi : Ds.veil) : null,
            borderRadius: BorderRadius.circular(DsGeom.radius),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${sourceKindLabel(source.kind)} · ${source.site}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsStyle.ui(DsText.eyebrow, color: Ds.low),
                    ),
                    if (gist.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        gist,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DsStyle.ui(DsText.ui, color: Ds.mid),
                      ),
                    ],
                  ],
                ),
              ),
              Press(
                onPressed: onToggle,
                semanticLabel: kept ? 'Kept. Drop ${source.title}' : 'Dropped. Keep ${source.title}',
                builder: (context, _) => SizedBox(
                  width: 48,
                  height: 44,
                  child: Center(
                    child: AnimatedContainer(
                      duration: DsMotion.duration,
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: kept ? Ds.accent : null,
                        shape: BoxShape.circle,
                        border: kept ? null : Border.all(color: Ds.edgeHi, width: 2),
                        boxShadow: kept ? [BoxShadow(color: Ds.accentMix(45), blurRadius: 12)] : null,
                      ),
                      child: kept ? Icon(LucideIcons.check, size: 15, color: Ds.void_) : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

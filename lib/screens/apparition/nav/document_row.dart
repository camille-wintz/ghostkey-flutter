import 'package:flutter/material.dart';

import '../../../core/dates.dart';
import '../../../core/plan_markers.dart';
import '../../../ds/tokens.dart';
import '../../../ui/dot.dart';
import '../../../ui/press.dart';
import 'nav_extents.dart';

/// What stands in the lead column: a chapter's number, or a mark. [lit] is
/// the open document's, in the accent.
typedef RowLead = Widget Function(bool lit);

/// The serif sits higher in its line than the title's face does: the number is
/// let down until the two stand on one line.
RowLead numberLead(int number) =>
    (lit) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        '$number',
        style: DsStyle.prose(
          lit ? DsText.title : const DsStep(19, 26),
          color: lit ? Ds.accent : Ds.low,
        ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );

RowLead iconLead(IconData icon) => (lit) => Icon(icon, size: lit ? 20 : 18, color: lit ? Ds.accent : Ds.low);

/// One chapter or note in its list: a number or a mark, the title, how long
/// it is, and the plan's dot. No rule under it — the rows part by their own
/// air. [active] is the document you're in, drawn as the list's one big thing:
/// a raised card, glowing, that says when it was last written.
class DocumentRow extends StatelessWidget {
  const DocumentRow({
    super.key,
    required this.title,
    required this.onTap,
    required this.active,
    this.lead,
    this.untitled = false,
    this.length,
    this.updatedAt = '',
    this.marker,
    this.hint,
    this.semanticLead,
    this.onLongPress,
  });

  final String title;

  /// Null for a page that takes no number (a dedication, a prologue): its
  /// title then starts on the left edge, with no gap where one would be.
  final RowLead? lead;

  /// The title stands in for one not given yet.
  final bool untitled;

  /// How long it is, or what it says when it is empty.
  final String? length;
  final String updatedAt;
  final PlanMarker? marker;
  final bool active;

  /// What a hold does, for a screen reader.
  final String? hint;

  /// Said before the title: "Chapter 4".
  final String? semanticLead;
  final VoidCallback onTap;

  /// The row's menu on a hold, while a search has rows out of their places
  /// and nothing lifts.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final row = Semantics(
      selected: active,
      hint: hint,
      child: Press(
        onPressed: onTap,
        onLongPress: onLongPress,
        semanticLabel: [?semanticLead, title, ?length, if (active) 'open', ?marker?.label].join(', '),
        builder: (context, pressed) => AnimatedContainer(
          duration: DsMotion.duration,
          padding: const EdgeInsets.symmetric(horizontal: navRowInset),
          decoration: BoxDecoration(
            color: active ? (pressed ? Ds.raiseLit : Ds.raise) : (pressed ? Ds.veil : Ds.accentMix(0)),
            borderRadius: BorderRadius.circular(DsGeom.radius),
            boxShadow: [if (active) BoxShadow(color: Ds.accentMix(28), blurRadius: 18, spreadRadius: -2)],
          ),
          child: Row(
            children: [
              if (lead case final lead?)
                SizedBox(
                  width: navLeadWidth,
                  child: Align(alignment: Alignment.centerLeft, child: lead(active)),
                ),
              Expanded(child: active ? _openTitle() : _title()),
              if (length case final length?) ...[
                const SizedBox(width: 12),
                Text(
                  length,
                  style: DsStyle.ui(
                    DsText.ui,
                    color: active ? Ds.mid : Ds.low,
                  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ],
              // The column stays without a dot, so the lengths line up.
              SizedBox(
                width: 20,
                child: marker == null
                    ? null
                    : Align(
                        alignment: Alignment.centerRight,
                        child: Dot(color: marker!.color, size: 6, glow: false),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
    return active
        ? Container(height: openDocumentHeight, padding: const EdgeInsets.symmetric(vertical: 6), child: row)
        : SizedBox(height: documentRowHeight, child: row);
  }

  Widget _title() => Text(
    title,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: untitled
        ? DsStyle.prose(const DsStep(16, 26), color: Ds.low).copyWith(fontStyle: FontStyle.italic)
        : DsStyle.ui(const DsStep(16, 26), color: Ds.soft),
  );

  Widget _openTitle() {
    final edited = relativeTime(updatedAt);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DsStyle.ui(const DsStep(16, 24), color: Ds.hi, weight: FontWeight.w600),
        ),
        Text(
          edited.isEmpty ? 'Where you are now' : 'Last written $edited',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DsStyle.prose(const DsStep(15, 20), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}

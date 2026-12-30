import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/text.dart';
import 'missing_place_row.dart';

/// A sketch looked over, before it becomes a map: the photo as it will be
/// used (turned upright when it came in sideways), the places it leaves out
/// with a line each for where they go, and the one choice — keep it as drawn
/// or have it drawn again — at the bottom, under the thumb. A finished map is
/// used as it is; redrawing it asks first what should change. The desk's SketchReview, as a page.
class SketchReview extends StatefulWidget {
  const SketchReview({super.key, required this.check, required this.photo, required this.onDraw});
  final MapSketchCheck check;
  final Uint8List photo;
  final void Function(bool keep, Map<String, String> wheres, String changes) onDraw;

  @override
  State<SketchReview> createState() => _SketchReviewState();
}

class _SketchReviewState extends State<SketchReview> {
  late final Map<String, TextEditingController> _wheres = {
    for (final m in widget.check.missing) m.name: TextEditingController(),
  };

  final _changes = TextEditingController();

  /// A finished map is to be redrawn: its changes are being listed.
  bool _asking = false;

  @override
  void dispose() {
    _changes.dispose();
    for (final c in _wheres.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _draw(bool keep) =>
      widget.onDraw(keep, {for (final e in _wheres.entries) e.key: e.value.text}, keep ? '' : _changes.text.trim());

  @override
  Widget build(BuildContext context) {
    final check = widget.check;
    final missing = check.missing.length;
    final title = _asking
        ? 'What should change?'
        : check.finished
        ? "This one's finished"
        : switch (missing) {
            0 => 'Everything is on it',
            1 => "One place isn't on it yet",
            _ => "$missing places aren't on it yet",
          };
    final line = [
      if (check.turned != 0) "It came in sideways, so it's been turned the right way up.",
      if (_asking)
        'List everything you want different. The changes are made on your own map, and the rest of it is kept.'
      else if (check.finished)
        "It's used just as it was made. Its names are read off it so trips and who's where can find them."
      else if (missing > 0)
        'Say where each one goes and it is added. Leave a line blank to keep that place off.'
      else
        'Keep it just as you drew it, or have it drawn again as a finished map.',
    ].join(' ');

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Eyebrow(check.finished ? 'Your map' : 'Your sketch'),
              const SizedBox(height: 8),
              BrandTitle(title),
              const SizedBox(height: 8),
              Text(
                line,
                style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Ds.surf, borderRadius: BorderRadius.circular(DsGeom.radius)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: RotatedBox(
                      quarterTurns: check.turned ~/ 90,
                      child: Image.memory(
                        widget.photo,
                        fit: BoxFit.contain,
                        semanticLabel: check.finished ? 'Your map' : 'Your sketch',
                      ),
                    ),
                  ),
                ),
              ),
              if (_asking) ...[
                const SizedBox(height: 20),
                Semantics(
                  label: 'What should change on the map',
                  child: GkField(
                    controller: _changes,
                    placeholder: 'Move the inn to the north bank\nAdd a bridge over the river',
                    autofocus: true,
                    minLines: 5,
                    maxLines: 12,
                    maxLength: 2000,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
              for (final m in check.missing) ...[
                const SizedBox(height: 20),
                MissingPlaceRow(name: m.name, hint: m.hint, where: _wheres[m.name]!),
              ],
            ],
          ),
        ),
        Container(
          color: Ds.panel,
          padding: EdgeInsets.fromLTRB(24, 14, 24, 14 + MediaQuery.paddingOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _asking
                ? [
                    GkButton(
                      label: 'Redraw it with these changes',
                      wide: true,
                      disabled: _changes.text.trim().isEmpty,
                      onPressed: () => _draw(false),
                    ),
                    const SizedBox(height: 8),
                    GkButton(
                      label: 'Back',
                      variant: ButtonVariant.outline,
                      wide: true,
                      onPressed: () => setState(() => _asking = false),
                    ),
                  ]
                : check.finished
                ? [
                    GkButton(label: 'Use this map', wide: true, onPressed: () => _draw(true)),
                    const SizedBox(height: 8),
                    GkButton(
                      label: 'Redraw it with changes',
                      variant: ButtonVariant.outline,
                      wide: true,
                      onPressed: () => setState(() => _asking = true),
                    ),
                  ]
                : [
                    GkButton(label: 'Draw it again as a finished map', wide: true, onPressed: () => _draw(false)),
                    const SizedBox(height: 8),
                    GkButton(
                      label: 'Keep it as I drew it',
                      variant: ButtonVariant.outline,
                      wide: true,
                      onPressed: () => _draw(true),
                    ),
                  ],
          ),
        ),
      ],
    );
  }
}

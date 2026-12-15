import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../media/photo.dart';
import '../../ui/add_link.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/text.dart';
import '../../veil/new_map.dart';
import 'map_start_card.dart';

/// The question, large; what the map is of (required — it tells the drawing
/// what to lay out); and the two ways in. On the phone the sketch leads: the
/// camera is right there.
class NewMapStart extends StatelessWidget {
  const NewMapStart({super.key, required this.name, required this.failure, required this.flow});
  final TextEditingController name;
  final String? failure;
  final NewMapFlow flow;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: name,
    builder: (context, _) {
      final named = name.text.trim();
      final ready = named.isNotEmpty;
      return ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandTitle('Where does it all happen?'),
                const SizedBox(height: 10),
                Text(
                  'Draw the map of your world, then plan the journeys across it.',
                  style: DsStyle.prose(DsText.prose, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 24),
                const Eyebrow('What is this map of?'),
                const SizedBox(height: 10),
                GkField(
                  controller: name,
                  placeholder: 'The Kingdom of Aldermere, the old quarter…',
                  maxLength: 120,
                  textInputAction: TextInputAction.done,
                ),
                if (!ready) ...[
                  const SizedBox(height: 8),
                  Text(
                    "Name it first, so it's drawn as the right place.",
                    style: DsStyle.prose(DsText.body, color: Ds.low).copyWith(fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          MapStartCard(
            lit: true,
            glyph: '✎',
            kicker: 'From your sketch',
            title: 'You drew it already',
            blurb: "Photograph the map in your notebook. It's turned upright and checked against your book first.",
            actions: [
              GkButton(
                label: 'Take a photo',
                leading: const Icon(LucideIcons.camera, size: 16),
                disabled: !ready,
                onPressed: () => flow.sketch(PhotoSource.camera, named),
              ),
              AddLink(
                icon: LucideIcons.image,
                label: 'Choose from photos',
                onPressed: ready ? () => flow.sketch(PhotoSource.photos, named) : null,
              ),
            ],
          ),
          const SizedBox(height: 14),
          MapStartCard(
            glyph: '❧',
            kicker: 'From the book',
            title: 'Let the story draw it',
            blurb: 'Every place your chapters name, laid out from what they say about where it lies.',
            actions: [
              GkButton(
                label: 'Draw it from the book',
                variant: ButtonVariant.outline,
                leading: const Icon(LucideIcons.bookOpen, size: 16),
                disabled: !ready,
                onPressed: () => flow.fromBook(named),
              ),
            ],
          ),
          if (failure case final failure?) ...[
            const SizedBox(height: 16),
            Text(failure, textAlign: TextAlign.center, style: DsStyle.ui(DsText.ui, color: Ds.attention300)),
          ],
        ],
      );
    },
  );
}

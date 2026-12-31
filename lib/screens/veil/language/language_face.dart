import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/glossary.dart';
import '../../../ui/surface.dart';
import '../../../ui/text.dart';

/// A language has no picture, so one of its own words is its face: the word
/// large over the name's ghosted initial, and how many words it holds. The
/// desk's `LanguageAside`.
class LanguageFace extends StatelessWidget {
  const LanguageFace({super.key, required this.name, required this.word, required this.count});
  final String name;
  final GlossaryWord word;
  final int count;

  @override
  Widget build(BuildContext context) => LitSurface(
    clip: true,
    padding: EdgeInsets.zero,
    child: Stack(
      children: [
        Positioned(
          top: -34,
          right: 8,
          child: ExcludeSemantics(
            child: Text(
              name.isEmpty ? '' : name.characters.first,
              style: DsStyle.prose(const DsStep(208, 208), color: Ds.accentMix(10)),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 224, minWidth: double.infinity),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('A word of it'),
                const SizedBox(height: 4),
                Text(
                  word.word,
                  style: DsStyle.prose(DsText.display, weight: FontWeight.w500).copyWith(fontStyle: FontStyle.italic),
                ),
                if (word.meaning.isNotEmpty)
                  Text(
                    word.meaning,
                    style: DsStyle.prose(DsText.prose, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                  ),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$count', style: DsStyle.prose(DsText.title)),
                      TextSpan(
                        text: '  ${count == 1 ? 'word' : 'words'} in its dictionary',
                        style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

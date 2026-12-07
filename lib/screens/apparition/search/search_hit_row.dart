import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../search/book_search.dart';
import '../../../ui/press.dart';

/// One passage under its chapter: the matched words lit, the rest prose.
class SearchHitRow extends StatelessWidget {
  const SearchHitRow({super.key, required this.hit, required this.onOpen});
  final SearchHit hit;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final prose = DsStyle.prose(DsText.body, color: Ds.mid);
    return Press(
      onPressed: onOpen,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: pressed ? Ds.raise : Ds.accentMix(0),
          borderRadius: BorderRadius.circular(DsGeom.radius - 4),
        ),
        child: Text.rich(
          TextSpan(
            style: prose,
            children: [
              TextSpan(text: hit.before),
              if (hit.match.isNotEmpty)
                TextSpan(
                  text: hit.match,
                  style: prose.copyWith(color: Ds.accent200, backgroundColor: Ds.accentMix(18)),
                ),
              TextSpan(text: hit.after),
            ],
          ),
          maxLines: hit.match.isEmpty ? 5 : 3,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

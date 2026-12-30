import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/dot.dart';
import '../../ui/field.dart';

/// A place the books name that the sketch leaves out: its name, where the
/// books put it, and the author's line for where it goes. Blank keeps it off.
class MissingPlaceRow extends StatelessWidget {
  const MissingPlaceRow({super.key, required this.name, required this.hint, required this.where});
  final String name;
  final String? hint;
  final TextEditingController where;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Dot(color: Ds.attention),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              name,
              style: DsStyle.prose(DsText.prose, color: Ds.hi, weight: FontWeight.w500),
            ),
          ),
        ],
      ),
      if (hint case final hint?) ...[
        const SizedBox(height: 4),
        Text(
          hint,
          style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
        ),
      ],
      const SizedBox(height: 8),
      Semantics(
        label: 'Where $name goes',
        child: GkField(controller: where, placeholder: 'Where does it go?', textInputAction: TextInputAction.next),
      ),
    ],
  );
}

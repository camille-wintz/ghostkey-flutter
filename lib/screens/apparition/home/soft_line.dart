import 'package:flutter/widgets.dart';

import '../../../ds/tokens.dart';

/// The home's quiet italic line: the words beside a figure, the sentence under
/// a section's name.
class SoftLine extends StatelessWidget {
  const SoftLine(this.text, {super.key, this.align});
  final String text;
  final TextAlign? align;

  static final TextStyle style = DsStyle.prose(
    const DsStep(17, 24),
    color: Ds.mid,
  ).copyWith(fontStyle: FontStyle.italic);

  @override
  Widget build(BuildContext context) => Text(text, textAlign: align, style: style);
}

import 'package:flutter/widgets.dart';

import '../../../ds/tokens.dart';

/// What a list says instead of rows.
class NavMessage extends StatelessWidget {
  const NavMessage(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
    child: Text(text, style: DsStyle.ui(const DsStep(16, 26), color: Ds.low)),
  );
}

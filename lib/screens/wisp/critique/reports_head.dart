import 'package:flutter/widgets.dart';

import '../../../ds/tokens.dart';
import 'report_row.dart';
import 'wisp_flame.dart';

/// The top of the Reports tab.
class ReportsHead extends StatelessWidget {
  const ReportsHead({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(ReportRow.margin, 8, ReportRow.margin, 0),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Reports', style: DsStyle.prose(const DsStep(30, 38), weight: FontWeight.w500)),
              ),
              const SizedBox(height: 4),
              Text('What the light turned up.', style: DsStyle.ui(const DsStep(16, 24), color: Ds.mid)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        const WispFlame(),
      ],
    ),
  );
}

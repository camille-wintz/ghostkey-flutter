import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/jobs.dart';
import '../../ui/button.dart';
import '../../ui/job_running.dart';
import '../../ui/text.dart';
import '../mara/chapters/status_dot.dart';

/// The research while it reads: how many pages so far, ghosted large, what it
/// is doing now, and the word that leaving is fine.
class ResearchGathering extends StatelessWidget {
  const ResearchGathering({super.key, required this.progress});
  final JobProgress? progress;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final count = p != null && !p.indeterminate && p.current > 0 ? '${p.current}' : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DsGeom.panelPad),
      child: Column(
        children: [
          const SizedBox(height: 24),
          SizedBox(
            height: 150,
            child: count == null
                ? null
                : Text(count, style: DsStyle.prose(const DsStep(168, 150), color: Ds.hi.withValues(alpha: 0.14))),
          ),
          const BrandTitle('Gathering the sources…', align: TextAlign.center),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StatusDot(Ds.accent),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  jobProgressLine(p, 'Starting the research'),
                  textAlign: TextAlign.center,
                  style: DsStyle.prose(const DsStep(17, 24), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            'It keeps going if you leave. Your boards show it running.',
            textAlign: TextAlign.center,
            style: DsStyle.ui(DsText.ui, color: Ds.low),
          ),
          const SizedBox(height: 10),
          GkButton(
            label: 'Back to boards',
            variant: ButtonVariant.outline,
            wide: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/surface.dart';

/// One thing that can come back: when it is from or what it is called, how
/// long it is, and its first words where there are any to know it by.
class RecoveryCard extends StatelessWidget {
  const RecoveryCard({
    super.key,
    required this.title,
    required this.detail,
    required this.onPressed,
    this.opening,
  });

  final String title;
  final String detail;
  final String? opening;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Surface(
    padding: const EdgeInsets.fromLTRB(18, 14, 12, 16),
    onPressed: onPressed,
    semanticLabel: '$title, $detail',
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.prose(const DsStep(20, 26), weight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(detail, style: DsStyle.ui(DsText.ui, color: Ds.mid)),
              if (opening case final opening? when opening.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  opening,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Icon(LucideIcons.chevronRight, size: 18, color: Ds.low),
      ],
    ),
  );
}

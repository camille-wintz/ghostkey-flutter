import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../mara/series_plot.dart';
import '../../../server/providers.dart';
import '../../../ui/press.dart';
import '../../../ui/text.dart';
import 'series_number_sheet.dart';
import 'series_sheet.dart';

/// Which series the book is in and which book of it this is, each a door to
/// the sheet that changes it. The number shows once the series holds two books.
class SeriesSection extends ConsumerWidget {
  const SeriesSection({super.key, required this.projectId, required this.seriesId});
  final String projectId;
  final String seriesId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = ref.watch(seriesByIdProvider).value;
    final books = ref.watch(seriesBooksProvider(seriesId)).value;
    final at = books?.indexWhere((b) => b.id == projectId) ?? -1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Eyebrow('Series'),
        const SizedBox(height: 4),
        UiText('Books in a series share one world bible.', step: DsText.ui, color: Ds.low),
        const SizedBox(height: 10),
        _Door(
          label: 'Change series',
          value: series == null ? '…' : seriesLabel(series, seriesId) ?? 'Not in a series',
          onPressed: () => showSeriesSheet(context, projectId),
        ),
        if (books != null && books.length > 1 && at >= 0)
          _Door(
            label: 'Change number in the series',
            value: 'Book ${at + 1} of ${books.length}',
            onPressed: () => showSeriesNumberSheet(context, projectId: projectId, seriesId: seriesId),
          ),
      ],
    );
  }
}

/// A setting read back as a row that opens the sheet changing it.
class _Door extends StatelessWidget {
  const _Door({required this.label, required this.value, required this.onPressed});
  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => Container(
      constraints: const BoxConstraints(minHeight: DsGeom.row),
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: pressed ? Ds.veilHi : Ds.veil,
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.ui(DsText.body, color: Ds.hi),
            ),
          ),
          const SizedBox(width: 12),
          Icon(LucideIcons.chevronRight, size: 17, color: Ds.mid),
        ],
      ),
    ),
  );
}

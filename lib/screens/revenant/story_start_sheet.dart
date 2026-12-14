import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';

/// Before the first timeline goes on an undated series: when the story
/// starts, the one date every timeline counts from. `start` is the author's
/// words, empty when the book's own date will do; null is back to the list.
/// The whole answer is null when the sheet was closed. The server reads the
/// date, in any language an author writes one, and refuses what isn't one.
Future<({String? start})?> showStoryStartSheet(BuildContext context, {required String name}) =>
    showGkSheet<({String? start})>(
      context,
      header: SheetHeader(
        eyebrow: 'Timelines in your book',
        onBack: () => Navigator.of(context).pop((start: null)),
        onClose: () => Navigator.of(context).pop(),
      ),
      builder: (sheet) => _StoryStartForm(name: name),
    );

class _StoryStartForm extends StatefulWidget {
  const _StoryStartForm({required this.name});
  final String name;

  @override
  State<_StoryStartForm> createState() => _StoryStartFormState();
}

class _StoryStartFormState extends State<_StoryStartForm> {
  final _start = TextEditingController();

  @override
  void dispose() {
    _start.dispose();
    super.dispose();
  }

  void _add() => Navigator.of(context).pop((start: _start.text.trim()));

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandTitle('When does the story start?', size: BrandTitleSize.chrome),
          const SizedBox(height: 4),
          Text(
            'Every timeline counts from this one date — ${widget.name} first, then the rest.',
            style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 16),
          GkField(
            controller: _start,
            placeholder: '14 March 1998, year 312',
            autocorrect: false,
            maxLength: 80,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _add(),
          ),
          const SizedBox(height: 6),
          UiText(
            "Leave it empty if the book says, or if it doesn't matter — it will count from year 1.",
            step: DsText.ui,
            color: Ds.low,
          ),
          const SizedBox(height: 16),
          GkButton(wide: true, label: 'Add ${widget.name}', onPressed: _add),
        ],
      ),
    ),
  );
}

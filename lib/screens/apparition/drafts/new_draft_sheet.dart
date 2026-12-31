import 'package:flutter/material.dart';

import '../../../server/dto/drafts.dart';
import '../../../ui/button.dart';
import '../../../ui/choice_row.dart';
import '../../../ui/field.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';

/// Name a new draft and say what it starts with. Resolves with what was asked
/// for; the page makes it.
Future<NewDraft?> showNewDraftSheet(BuildContext context, List<BookDraft> drafts) => showGkSheet<NewDraft>(
  context,
  maxHeightFraction: 0.9,
  header: SheetHeader(eyebrow: 'New draft', onClose: () => Navigator.of(context).pop()),
  builder: (_) => NewDraftForm(drafts: drafts),
);

const Map<DraftStart, (String, String)> _starts = {
  DraftStart.prose: ('Copy chapters and prose', 'An exact copy to revise in place.'),
  DraftStart.structure: ('Copy structure only', 'The same chapters, empty.'),
  DraftStart.blank: ('Blank', 'No chapters.'),
};

class NewDraftForm extends StatefulWidget {
  const NewDraftForm({super.key, required this.drafts});
  final List<BookDraft> drafts;

  @override
  State<NewDraftForm> createState() => _NewDraftFormState();
}

class _NewDraftFormState extends State<NewDraftForm> {
  final _name = TextEditingController();
  var _start = DraftStart.prose;
  late String _from = widget.drafts.firstWhere((d) => d.isActive, orElse: () => widget.drafts.first).id;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(NewDraft(name: name, start: _start, fromId: _from));
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GkField(
          controller: _name,
          placeholder: 'Second draft',
          maxLength: 120,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 18),
        const Eyebrow('Starts with'),
        const SizedBox(height: 10),
        for (final MapEntry(key: start, value: (title, detail)) in _starts.entries)
          ChoiceRow(
            title: title,
            detail: detail,
            selected: start == _start,
            onPressed: () => setState(() => _start = start),
          ),
        if (_start != DraftStart.blank && widget.drafts.length > 1) ...[
          const SizedBox(height: 14),
          const Eyebrow('Copy from'),
          const SizedBox(height: 10),
          for (final draft in widget.drafts)
            ChoiceRow(
              title: draft.name,
              detail: draft.isActive ? "You're writing in this one" : 'Another draft',
              selected: draft.id == _from,
              onPressed: () => setState(() => _from = draft.id),
            ),
        ],
        const SizedBox(height: 18),
        GkButton(
          label: 'Create and open',
          wide: true,
          lit: true,
          disabled: _name.text.trim().isEmpty,
          onPressed: _submit,
        ),
      ],
    ),
  );
}

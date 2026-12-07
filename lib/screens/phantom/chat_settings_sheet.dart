import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../chat/model_access.dart';
import '../../chat/models.dart';
import '../../chat/refusals.dart';
import '../../chat/work_modes.dart';
import '../../chat/review/providers.dart';
import '../../ds/tokens.dart';
import '../../server/analytics/gate.dart';
import '../../server/chat/batches.dart';
import '../../server/dto/chat.dart';
import '../../server/dto/models.dart';
import '../../server/providers.dart';
import '../../ui/press.dart';
import '../../ui/sheet.dart';
import 'book_context_sheet.dart';
import 'plan_notice.dart';

/// The conversation's settings, the desktop's "Chat settings" modal: which
/// model answers, and whether it may write in the manuscript. Both apply from
/// the next message on, so each choice lands the moment it is pressed and the
/// sheet stays open to show it. What the conversation is for heads it once it
/// has a mode ([mode]; null hides the section — none yet, or an empty book's,
/// which is the server's to keep). The book's context — the desktop's header
/// button beside the chat — opens from here too, in its own sheet. [model] is the author's pick, null for none
/// yet — the catalog's default row shows as selected then.
Future<void> showChatSettingsSheet(
  BuildContext context, {
  required String projectId,
  required String? model,
  required bool manuscriptWrites,
  required ValueChanged<String> onModel,
  required ValueChanged<bool> onManuscriptWrites,
  ChatWorkMode? mode,
  ValueChanged<ChatWorkMode>? onMode,
}) => showGkSheet<void>(
  context,
  header: SheetHeader(eyebrow: 'Chat settings', onClose: () => Navigator.of(context).pop()),
  builder: (context) => _ChatSettings(
    projectId: projectId,
    model: model,
    manuscriptWrites: manuscriptWrites,
    onModel: onModel,
    onManuscriptWrites: onManuscriptWrites,
    mode: mode,
    onMode: onMode,
  ),
);

class _ChatSettings extends ConsumerStatefulWidget {
  const _ChatSettings({
    required this.projectId,
    required this.model,
    required this.manuscriptWrites,
    required this.onModel,
    required this.onManuscriptWrites,
    this.mode,
    this.onMode,
  });

  final String projectId;
  final String? model;
  final bool manuscriptWrites;
  final ValueChanged<String> onModel;
  final ValueChanged<bool> onManuscriptWrites;
  final ChatWorkMode? mode;
  final ValueChanged<ChatWorkMode>? onMode;

  @override
  ConsumerState<_ChatSettings> createState() => _ChatSettingsState();
}

class _ChatSettingsState extends ConsumerState<_ChatSettings> {
  late String? _model = widget.model;
  late bool _writes = widget.manuscriptWrites;
  late ChatWorkMode? _mode = widget.mode;

  @override
  void initState() {
    super.initState();
    // A catalog that failed (offline at first read) stays failed until
    // asked again; opening the picker is the ask.
    if (ref.read(modelCatalogProvider).hasError) ref.invalidate(modelCatalogProvider);
  }

  void _pickModel(CatalogModel def) {
    final access = modelAccess(ref.read(accessProvider).value, def);
    if (!access.granted) {
      // A locked row makes no request, so this side reports the wall.
      final capability = def.capability;
      if (capability != null) reportGateShown(GateKind.plan, capability);
      showPlanNotice(context, PlanDenied(what: def.name, requiredPlan: access.requiredPlan, capability: capability));
      return;
    }
    setState(() => _model = def.id);
    widget.onModel(def.id);
  }

  void _pickMode(ChatWorkMode mode) {
    setState(() => _mode = mode);
    widget.onMode?.call(mode);
  }

  void _pickWrites(bool writes) {
    setState(() => _writes = writes);
    widget.onManuscriptWrites(writes);
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(accessProvider).value;
    final surface = ref.watch(chatModelsProvider);
    final failed = ref.watch(modelCatalogProvider).hasError;
    final selected = _model ?? surface?.defaultId;
    final brief = ref.watch(projectProvider(widget.projectId)).value?.project.authorBrief ?? '';
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        if ((_mode, widget.onMode) case (final mode?, _?)) ...[
          const _SectionLabel('This conversation'),
          for (final choice in workModeChoices(mode))
            _SettingRow(
              icon: choice.icon,
              label: choice.label,
              detail: choice.hint,
              selected: choice.mode == mode,
              onPressed: () => _pickMode(choice.mode),
            ),
        ],
        const _SectionLabel('Book'),
        _SettingRow(
          icon: LucideIcons.notebookPen,
          label: brief.isEmpty ? 'Add book context' : 'Book context',
          detail: brief.isEmpty ? 'Genre, audience, where the draft stands, what you want feedback on.' : brief,
          detailLines: 2,
          selected: false,
          onPressed: () => showBookContextSheet(context, projectId: widget.projectId, current: brief),
        ),
        const _SectionLabel('Manuscript'),
        _SettingRow(
          icon: LucideIcons.penLine,
          label: 'Write in the manuscript',
          detail: 'The assistant may change a passage of a chapter when you ask it to.',
          selected: _writes,
          onPressed: () => _pickWrites(true),
        ),
        _SettingRow(
          icon: LucideIcons.lock,
          label: 'Read only',
          detail: 'The assistant reads and advises; it never touches the text.',
          selected: !_writes,
          onPressed: () => _pickWrites(false),
        ),
        _SettingRow(
          icon: LucideIcons.wandSparkles,
          label: 'Apply line edits automatically',
          detail: 'Holds for all your books. Off, a line edit leaves notes for you to apply.',
          detailLines: 2,
          selected: ref.watch(autoLineEditProvider).value == true,
          onPressed: () async {
            await setAutoLineEdit(ref.read(autoLineEditProvider).value != true);
            ref.invalidate(autoLineEditProvider);
          },
        ),
        const _SectionLabel('Model'),
        // No fallback list: nothing to pick until the catalog lands, and a
        // send meanwhile names no model, so the server's default answers.
        if (surface == null || surface.models.isEmpty)
          _Note(failed ? 'The models could not load. The default model answers until they do.' : 'Loading the models…')
        else
          for (final def in surface.models)
            _SettingRow(
              label: def.name,
              selected: def.id == selected,
              locked: !modelAccess(snapshot, def).granted,
              onPressed: () => _pickModel(def),
            ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
    child: Text(text.toUpperCase(), style: DsStyle.eyebrow(color: Ds.accent300)),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    child: Text(text, style: DsStyle.ui(DsText.ui, color: Ds.mid)),
  );
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.icon,
    this.detail,
    this.detailLines,
    this.locked = false,
  });

  final IconData? icon;
  final String label;
  final String? detail;
  final int? detailLines;
  final bool selected;
  final bool locked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ink = locked ? Ds.faint : (selected ? Ds.accent : Ds.soft);
    return Press(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        color: pressed ? Ds.veil : const Color(0x00000000),
        child: Row(
          crossAxisAlignment: detail == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Icon(icon, size: 15, color: selected ? Ds.accent : Ds.mid),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: DsStyle.ui(DsText.body, color: ink, weight: selected ? FontWeight.w600 : FontWeight.w400),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail!,
                      maxLines: detailLines,
                      overflow: detailLines == null ? null : TextOverflow.ellipsis,
                      style: DsStyle.ui(DsText.ui, color: Ds.mid),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (locked)
              Icon(LucideIcons.lock, size: 14, color: Ds.faint)
            else if (selected)
              Icon(LucideIcons.check, size: 16, color: Ds.accent),
          ],
        ),
      ),
    );
  }
}

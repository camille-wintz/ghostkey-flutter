import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../drafts/open_draft.dart';
import '../../../drafts/providers.dart';
import '../../../drafts/save_first.dart';
import '../../../recovery/words.dart';
import '../../../server/dto/drafts.dart';
import '../../../server/errors.dart';
import '../../../server/projects/drafts.dart';
import '../../../ui/add_button.dart';
import '../../../ui/confirm_sheet.dart';
import '../../../ui/menu_sheet.dart';
import '../../../ui/name_sheet.dart';
import '../../../ui/state_screen.dart';
import '../apparition_screen.dart';
import '../nav/chapter_nav_state.dart';
import '../recovery/recovery_list.dart';
import '../recovery/recovery_page.dart';
import '../room_alert.dart';
import '../tabs/apparition_tab.dart';
import 'draft_card.dart';
import 'new_draft_sheet.dart';

enum _Act { open, rename, delete }

/// Where a change of draft has got to. The page cannot be left during one.
enum _Step {
  /// The words typed in this draft are being saved.
  saving,

  /// The server is changing draft, or the book is being read again.
  opening,

  /// The draft may have changed and the book could not be read. Nothing of the
  /// old one may be shown until it is.
  unread,
}

/// The book's drafts: which one is being written in, the others to switch to,
/// rename or delete, and a new one from the +.
class DraftsScreen extends ConsumerStatefulWidget {
  const DraftsScreen({super.key, required this.state});
  final ChapterNavState state;

  @override
  ConsumerState<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends ConsumerState<DraftsScreen> {
  _Step? _step;

  /// Whether the draft now active is the one asked for.
  bool Function(String activeDraftId) _arrived = (_) => true;

  // Kept from the start: a change already asked for is seen through even if the
  // book is closed under it.
  late final ChapterNavState _state;
  late final String _projectId;
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _state = widget.state;
    _projectId = _state.projectId;
    _container = ProviderScope.containerOf(context, listen: false);
  }

  void _say(String title, Object error) {
    if (mounted) unawaited(showRoomAlert(context, title: title, message: messageFor(error)));
  }

  void _go(_Step? step) {
    if (mounted) setState(() => _step = step);
  }

  /// Save, ask the server for the other draft with [ask], then open it.
  Future<void> _change(Future<void> Function() ask, {required bool Function(String activeDraftId) arrived}) async {
    if (_step != null) return;
    _go(_Step.saving);
    try {
      if (_state.pending) throw StateError('The chapter list is still being saved. Try again in a moment.');
      await saveBeforeSwitch(_projectId);
    } catch (e) {
      _go(null);
      _say('Still in the same draft', e);
      return;
    }
    // The author closed the book while it saved: leave it in the draft it is in.
    if (!mounted) return;
    _go(_Step.opening);
    try {
      await ask();
    } on ServerError catch (e) {
      // No answer is not a refusal: the draft may have changed. The book says.
      if (e.code != 'network_error' && e.status < 500) {
        _go(null);
        _container.invalidate(projectDraftsProvider(_projectId));
        _say('Still in the same draft', e);
        return;
      }
    }
    _arrived = arrived;
    await _open();
  }

  Future<void> _open() async {
    _go(_Step.opening);
    final String active;
    try {
      active = (await readChangedBook(_container, _projectId)).project.activeDraftId;
    } catch (e) {
      debugPrint('[drafts] the changed book could not be read: $e');
      _go(_Step.unread);
      return;
    }
    if (!mounted) return;
    if (!_arrived(active)) {
      _go(null);
      _say('Still in the same draft', ServerError('network_error', 0));
      return;
    }
    // Every page under this one was drawn for the old draft's chapters.
    unawaited(
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: ApparitionScreen.route),
          builder: (_) => const ApparitionScreen(tab: ApparitionTab.chapters),
        ),
        (route) => route.isFirst,
      ),
    );
  }

  Future<void> _act(BookDraft draft, int count) async {
    final act = await showMenuSheet<_Act>(
      context,
      title: draft.name,
      entries: [
        if (!draft.isActive) const MenuEntry(icon: LucideIcons.penLine, label: 'Write in this draft', value: _Act.open),
        const MenuEntry(icon: LucideIcons.pencil, label: 'Rename', value: _Act.rename),
        if (!draft.isActive && count > 1)
          const MenuEntry(icon: LucideIcons.trash2, label: 'Delete', value: _Act.delete, destructive: true),
      ],
    );
    if (act == null || !mounted) return;
    switch (act) {
      case _Act.open:
        await _change(() => activateDraft(_projectId, draft.id), arrived: (active) => active == draft.id);
      case _Act.rename:
        await _rename(draft);
      case _Act.delete:
        await _delete(draft);
    }
  }

  Future<void> _rename(BookDraft draft) async {
    final name = await showNameSheet(
      context,
      eyebrow: 'Rename draft',
      current: draft.name,
      action: 'Rename',
      maxLength: 120,
    );
    if (name == null || name == draft.name) return;
    await _write(() => renameDraft(_projectId, draft.id, name), 'Could not rename the draft');
  }

  Future<void> _delete(BookDraft draft) async {
    final sure = await showConfirmSheet(
      context,
      eyebrow: 'Delete draft',
      title: 'Delete "${draft.name}"?',
      message: draft.chapterCount == 0
          ? 'This cannot be undone.'
          : '${chaptersLabel(draft.chapterCount)} will be deleted with it. This cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
      destructive: true,
    );
    if (sure) await _write(() => deleteDraft(_projectId, draft.id), 'Could not delete the draft');
  }

  Future<void> _write(Future<void> Function() write, String title) async {
    try {
      await write();
    } catch (e) {
      _say(title, e);
    }
    // After a refusal too: the list it was made against is out of date.
    if (mounted) ref.invalidate(projectDraftsProvider(_projectId));
  }

  Future<void> _create(List<BookDraft> drafts) async {
    final draft = await showNewDraftSheet(context, drafts);
    if (draft == null || !mounted) return;
    final known = {for (final d in drafts) d.id};
    await _change(() => createDraft(_projectId, draft), arrived: (active) => !known.contains(active));
  }

  @override
  Widget build(BuildContext context) {
    final provider = projectDraftsProvider(_projectId);
    final read = ref.watch(provider);
    final drafts = read.value;
    final step = _step;
    return PopScope(
      canPop: step == null,
      child: switch (step) {
        _Step.saving => const Scaffold(body: StateScreen(spinner: true, message: 'Saving your words…')),
        _Step.opening => const Scaffold(body: StateScreen(spinner: true, message: 'Opening the draft…')),
        _Step.unread => Scaffold(
          body: StateScreen(
            message: 'The book could not be read again.',
            detail: 'Your words are saved. It opens once the server answers.',
            actionLabel: 'Try again',
            onAction: _open,
          ),
        ),
        null => RecoveryPage(
          title: 'Drafts',
          trailing: drafts == null || drafts.isEmpty
              ? null
              : AddButton(semanticLabel: 'New draft', onPressed: () => _create(drafts)),
          body: RecoveryList<BookDraft>(
            read: read,
            failed: 'The drafts would not open',
            empty: 'No drafts here.',
            emptyDetail: 'Go back and open the book again.',
            lead: "One draft is the manuscript you're writing in. The others keep their own chapters.",
            onRetry: () => ref.invalidate(provider),
            itemBuilder: (context, draft) =>
                DraftCard(draft: draft, onPressed: () => _act(draft, drafts?.length ?? 0)),
          ),
        ),
      },
    );
  }
}

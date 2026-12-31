import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/projects.dart';
import '../../server/errors.dart';
import '../../server/projects/api.dart';
import '../../server/providers.dart';
import '../../store/active_project.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import 'bible_import.dart';
import 'docx_import.dart';
import 'empty_shelf_card.dart';
import 'file_import.dart';

/// The desk's New novel modal (ghost-key `NewNovelModal`), as a sheet: first
/// the question, as three doors, then the one picked. A book from scratch and
/// one started from a world bible are named by the author; a manuscript's is
/// named after its file. The empty shelf's doors open it past the question.
///
/// Every way ends in an open project, which swaps the whole shelf (and this
/// sheet with it) for the book. So the sheet holds while a request is going:
/// the project is being made either way, and the sheet is what opens it.
Future<void> showNewNovelSheet(BuildContext context, {NewNovelStep step = NewNovelStep.choose}) =>
    showGkSheet<void>(context, builder: (context) => _NewNovel(origin: step));

enum NewNovelStep { choose, scratch, manuscript, bible }

class _NewNovel extends ConsumerStatefulWidget {
  const _NewNovel({required this.origin});

  /// Where the sheet opened. Opened straight at one way in, there is no
  /// question to go back to.
  final NewNovelStep origin;

  @override
  ConsumerState<_NewNovel> createState() => _NewNovelState();
}

class _NewNovelState extends ConsumerState<_NewNovel> {
  final _title = TextEditingController();
  late NewNovelStep _step = widget.origin;
  bool _creating = false;
  bool _importing = false;
  String? _importStatus;
  String? _error;

  /// The import failed but its file went to the kept book's library: the
  /// chat can still bring it in.
  ImportHandoff? _handoff;

  bool get _pending => _creating || _importing;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _open(ProjectMeta project) {
    ref.invalidate(projectsProvider);
    // No navigate and no pop: the open project decides whether the shelf or
    // the book is mounted at the root, and this sheet goes with the shelf.
    ref.read(activeProjectProvider.notifier).open(project);
  }

  Future<void> _create() async {
    final title = _title.text.trim();
    if (title.isEmpty || _pending) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final project = await createProject(name: slugifyProjectName(title), title: title, starterChapter: true);
      _open(project);
    } catch (e) {
      if (mounted) setState(() => _error = messageFor(e));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _importManuscript() =>
      _runImport(() => importDocxAsProject(onProgress: _say, isAlive: () => mounted));

  Future<void> _importBible() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    await _runImport(() => importBibleAsProject(title: title, onProgress: _say, isAlive: () => mounted));
  }

  void _say(String line) {
    if (mounted) setState(() => _importStatus = line);
  }

  /// A file from a desk becomes a project of its own. The flow — pick, create,
  /// upload, follow the job — lives in file_import.dart.
  Future<void> _runImport(Future<FileImport> Function() import) async {
    if (_pending) return;
    setState(() {
      _importing = true;
      _importStatus = null;
      _error = null;
      _handoff = null;
    });
    try {
      final result = await import();
      if (!mounted) return;
      switch (result) {
        // Closing the picker is not a failure and says nothing.
        case FileImportCancelled():
          break;
        case FileImportFailed(:final message, :final kept, :final handoff):
          // The book was kept, and the shelf should show it.
          if (kept || handoff != null) ref.invalidate(projectsProvider);
          setState(() {
            _error = message;
            _handoff = handoff;
          });
        case FileImportDone(:final project):
          _open(project);
      }
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
          _importStatus = null;
        });
      }
    }
  }

  /// Into the kept book, landing in its chat with the file attached.
  void _importWithChat(ImportHandoff handoff) {
    ref.invalidate(projectsProvider);
    ref
        .read(activeProjectProvider.notifier)
        .open(handoff.project, chatLanding: (itemId: handoff.file.itemId, title: handoff.file.title));
  }

  void _close() {
    if (!_pending) Navigator.of(context).pop();
  }

  void _goTo(NewNovelStep step) => setState(() {
    _step = step;
    _error = null;
    _handoff = null;
  });

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_pending,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          eyebrow: 'New novel',
          onBack: _step != widget.origin && !_pending ? () => _goTo(widget.origin) : null,
          onClose: _close,
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: switch (_step) {
              NewNovelStep.choose => EmptyShelfCard(onPick: _goTo),
              NewNovelStep.scratch => _scratch(),
              NewNovelStep.manuscript => _manuscript(),
              NewNovelStep.bible => _bible(),
            },
          ),
        ),
      ],
    ),
  );

  Widget _scratch() => ListenableBuilder(
    listenable: _title,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titleField(onSubmitted: _create),
        const SizedBox(height: 16),
        ?_errorLine(),
        GkButton(
          label: 'Create novel',
          wide: true,
          busy: _creating,
          disabled: _title.text.trim().isEmpty,
          onPressed: _create,
        ),
      ],
    ),
  );

  Widget _manuscript() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      UiText('Word, EPUB, PDF or text.', color: Ds.soft),
      const SizedBox(height: 16),
      ?_errorLine(),
      ?_handoffBlock(),
      GkButton(label: 'Import manuscript', wide: true, busy: _importing, onPressed: _importManuscript),
      ?_statusLine(),
    ],
  );

  Widget _bible() => ListenableBuilder(
    listenable: _title,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titleField(onSubmitted: _importBible),
        const SizedBox(height: 10),
        UiText('Word, PDF, text, a spreadsheet, or a .zip of them.', step: DsText.ui, color: Ds.mid),
        const SizedBox(height: 16),
        ?_errorLine(),
        ?_handoffBlock(),
        GkButton(
          label: 'Import world bible',
          wide: true,
          busy: _importing,
          disabled: _title.text.trim().isEmpty,
          onPressed: _importBible,
        ),
        ?_statusLine(),
      ],
    ),
  );

  Widget _titleField({required VoidCallback onSubmitted}) => GkField(
    controller: _title,
    placeholder: 'Title',
    autofocus: true,
    autocorrect: false,
    enabled: !_pending,
    textInputAction: TextInputAction.go,
    onSubmitted: (_) => onSubmitted(),
  );

  /// A hundred-chapter manuscript is minutes of a spinner otherwise, and a
  /// spinner that long reads as a hang.
  Widget? _statusLine() => _importStatus == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(top: 10),
          child: UiText(_importStatus!, step: DsText.ui, color: Ds.low, align: TextAlign.center),
        );

  /// Hidden without the chat: the file stays in the library either way.
  Widget? _handoffBlock() {
    final handoff = _handoff;
    if (handoff == null || !ref.watch(capabilityProvider(roomFor(RoomKey.phantom).capability)).granted) return null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'The chat can still read it, and bring it in with you.',
            style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 10),
          GkButton(
            label: 'Import it with the chat',
            wide: true,
            disabled: _pending,
            onPressed: () => _importWithChat(handoff),
          ),
        ],
      ),
    );
  }

  Widget? _errorLine() => _error == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: UiText(_error!, step: DsText.ui, color: Ds.destructive),
        );
}

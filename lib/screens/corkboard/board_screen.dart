import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../corkboard/ask.dart';
import '../../corkboard/block_face.dart';
import '../../corkboard/board_editor.dart';
import '../../corkboard/board_math.dart';
import '../../corkboard/providers.dart';
import '../../ds/tokens.dart';
import '../../media/library.dart';
import '../../server/corkboard/api.dart';
import '../../server/dto/corkboard.dart';
import '../../server/dto/media.dart';
import '../../server/errors.dart';
import '../../ui/confirm_sheet.dart';
import '../../ui/menu_sheet.dart';
import '../../ui/name_sheet.dart';
import '../../ui/state_screen.dart';
import '../media/library_picker_screen.dart';
import '../phantom/phantom_screen.dart';
import 'board_bar.dart';
import 'board_dock.dart';
import 'board_viewer.dart';
import 'idea_sheet.dart';
import 'outline_view.dart';
import 'source_peek.dart';
import 'wiring_banner.dart';

/// One board on the phone: the board itself, or the same board read as an
/// outline. Ideas grow from the picked one with the plus (the desk's Tab);
/// wires are made by picking, never dragged.
class BoardScreen extends ConsumerStatefulWidget {
  const BoardScreen({super.key, required this.projectId, required this.boardId});
  final String projectId;
  final String boardId;

  @override
  ConsumerState<BoardScreen> createState() => _BoardScreenState();
}

enum BoardView { board, outline }

class _BoardScreenState extends ConsumerState<BoardScreen> {
  BoardEditor? _editor;
  BoardView _view = BoardView.board;

  /// Wiring: the block waiting for the author to tap the idea it goes under.
  String? _wiring;
  final _viewer = GlobalKey<BoardViewerState>();

  @override
  void dispose() {
    _editor?.dispose();
    super.dispose();
  }

  Map<String, MediaItem> get _items => {
    for (final i in ref.read(libraryProvider(widget.projectId)).value?.items ?? const <MediaItem>[]) i.id: i,
  };

  ResearchRun? get _run =>
      ref.read(researchRunsProvider(widget.projectId)).value?.where((r) => r.boardId == widget.boardId).firstOrNull;

  Future<void> _openIdea(String id) async {
    final editor = _editor!;
    editor.pick(id);
    final action = await showIdeaSheet(context, editor: editor, items: _items, blockId: id, run: _run);
    if (!mounted || action == null) return;
    switch (action) {
      case IdeaAction.grow:
        _grow(id);
      case IdeaAction.wire:
        setState(() => _wiring = id);
      case IdeaAction.ask:
        await _ask(id);
      case IdeaAction.remove:
        await _remove(id);
    }
  }

  void _grow(String id) {
    final editor = _editor!;
    final grown = editor.growFrom(id, heightsOf(editor.blocks, _items, run: _run));
    _viewer.currentState?.reveal(grown);
    _openIdea(grown);
  }

  void _tap(String id) {
    final editor = _editor!;
    if (_wiring != null) {
      editor.wire(_wiring!, id);
      setState(() => _wiring = null);
      return;
    }
    if (editor.picked == id) {
      _openIdea(id);
    } else {
      editor.pick(id);
    }
  }

  Future<void> _ask(String id) async {
    final block = _editor!.blocks.where((b) => b.id == id).firstOrNull;
    if (block == null) return;
    final navigator = Navigator.of(context);
    try {
      final arrival = await askAbout(widget.projectId, faceOf(block, _items, run: _run), run: _run);
      await navigator.pushNamed(PhantomScreen.route, arguments: arrival);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(messageFor(e))));
    }
  }

  Future<void> _remove(String id) async {
    final block = _editor!.blocks.where((b) => b.id == id).firstOrNull;
    if (block == null) return;
    final empty = block.isNote && block.note!.trim().isEmpty;
    if (!empty) {
      final yes = await showConfirmSheet(
        context,
        eyebrow: 'Take off the board',
        title: block.isNote ? 'Take this idea off the board?' : 'Take this off the board?',
        message: block.isNote
            ? 'Its words go with it. Ideas wired to it stay, loose.'
            : 'It stays in your library. Ideas wired to it stay, loose.',
        confirmLabel: 'Take it off',
        destructive: true,
      );
      if (!yes) return;
    }
    _editor!.remove(id);
  }

  void _addNote() {
    final at = _viewer.currentState?.centre() ?? const Offset(0, 0);
    final id = _editor!.addNote(at.dx - noteWidth / 2, at.dy - 40);
    _openIdea(id);
  }

  Future<void> _addPicture() async {
    final picked = await openLibraryPicker(context, projectId: widget.projectId, prompt: 'Pin a picture to the board');
    final item = picked?.firstOrNull;
    if (item == null || !mounted) return;
    final at = _viewer.currentState?.centre() ?? const Offset(0, 0);
    _editor!.pin(item.id, at.dx - pictureWidth / 2, at.dy - 90);
  }

  Future<void> _menu() async {
    final editor = _editor!;
    final choice = await showMenuSheet<String>(
      context,
      title: editor.name,
      entries: const [
        MenuEntry(icon: LucideIcons.pencil, label: 'Rename the board', value: 'rename'),
        MenuEntry(icon: LucideIcons.trash2, label: 'Delete the board', value: 'delete', destructive: true),
      ],
    );
    if (!mounted) return;
    if (choice == 'rename') {
      final name = await showNameSheet(context, eyebrow: 'Rename', current: editor.name, action: 'Rename');
      if (name != null && name.trim().isNotEmpty) {
        try {
          await editor.rename(name.trim());
          ref.invalidate(boardsProvider(widget.projectId));
        } catch (e) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(messageFor(e))));
        }
      }
    } else if (choice == 'delete') {
      final yes = await showConfirmSheet(
        context,
        eyebrow: 'Delete the board',
        title: 'Delete ${editor.name}?',
        message: 'The board goes, with its notes. Pictures stay in your library.',
        confirmLabel: 'Delete it',
        destructive: true,
      );
      if (!yes || !mounted) return;
      final navigator = Navigator.of(context);
      await deleteBoard(widget.projectId, widget.boardId);
      ref.invalidate(boardsProvider(widget.projectId));
      navigator.pop();
    }
  }

  /// Save, then have whoever still shows this board (its preview, on the page
  /// underneath) read it again.
  Future<void> _saveOnLeaving(BoardEditor editor, {required bool reread}) async {
    final container = ProviderScope.containerOf(context, listen: false);
    await editor.flush();
    if (reread) container.invalidate(boardProvider((projectId: widget.projectId, boardId: widget.boardId)));
  }

  @override
  Widget build(BuildContext context) {
    final board = ref.watch(boardProvider((projectId: widget.projectId, boardId: widget.boardId)));
    ref.watch(libraryProvider(widget.projectId));
    ref.watch(researchRunsProvider(widget.projectId));

    // Never from a copy still being read again: the first save sends every
    // block, and would put the old ones back.
    if (_editor == null && board.hasValue && !board.isLoading && !board.hasError) {
      _editor = BoardEditor(projectId: widget.projectId, board: board.value!);
    }
    final editor = _editor;
    if (editor == null) {
      return Scaffold(
        backgroundColor: Ds.void_,
        body: board.hasError
            ? StateScreen(
                message: 'Could not open the board.',
                detail: messageFor(board.error),
                actionLabel: 'Try Again',
                onAction: () => ref.invalidate(boardProvider((projectId: widget.projectId, boardId: widget.boardId))),
                secondaryActionLabel: 'Back',
                onSecondaryAction: () => Navigator.of(context).pop(),
              )
            : const StateScreen(spinner: true, message: 'Opening the board…'),
      );
    }

    final items = _items;
    final run = _run;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) => _saveOnLeaving(editor, reread: didPop),
      child: Scaffold(
        backgroundColor: Ds.void_,
        body: ListenableBuilder(
          listenable: editor,
          builder: (context, _) {
            final heights = heightsOf(editor.blocks, items, run: run);
            final faces = {for (final b in editor.blocks) b.id: faceOf(b, items, run: run)};
            final picked = editor.pickedBlock;
            final source = picked == null ? null : faces[picked.id]!.source;
            return Stack(
              children: [
                Positioned.fill(
                  child: _view == BoardView.board
                      ? BoardViewer(
                          key: _viewer,
                          editor: editor,
                          faces: faces,
                          heights: heights,
                          onTap: _tap,
                          onGrow: _grow,
                        )
                      : OutlineView(editor: editor, faces: faces, onOpen: _openIdea, onGrow: _grow),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  top: MediaQuery.paddingOf(context).top + 8,
                  child: BoardBar(
                    name: editor.name,
                    view: _view,
                    status: editor.status,
                    onBack: () => Navigator.of(context).maybePop(),
                    onView: (v) => setState(() => _view = v),
                    onMenu: _menu,
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: MediaQuery.paddingOf(context).bottom + 16,
                  child: _wiring != null
                      ? WiringBanner(onCancel: () => setState(() => _wiring = null))
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (source != null) ...[
                              SourcePeek(
                                source: source,
                                onRead: () => launchUrl(Uri.parse(source.url), mode: LaunchMode.externalApplication),
                                onAsk: () => _ask(picked!.id),
                              ),
                              const SizedBox(height: 10),
                            ],
                            BoardDock(
                              canAsk: picked != null,
                              onNote: _addNote,
                              onPicture: _addPicture,
                              onTidy: () => editor.tidy(heights),
                              onAsk: picked == null ? null : () => _ask(picked.id),
                            ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

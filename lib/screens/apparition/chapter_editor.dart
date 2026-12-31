import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/quota_refusals.dart';
import '../../autosave/autosave.dart';
import '../../rewards/claim.dart';
import '../../rewards/strike.dart';
import '../../rewards/strike_card.dart';
import '../../rewards/strikes.dart';
import '../../core/chapter_title.dart';
import '../../core/locate_quote.dart';
import '../../core/text_search.dart';
import '../../core/words.dart';
import '../../dictation/dock_height.dart';
import '../../ds/tokens.dart';
import '../../editor/capture_launchers.dart';
import '../../editor/editor_controller.dart';
import '../../editor/inline_markdown.dart';
import '../../inline_edit/answer.dart';
import '../../inline_edit/inline_edit.dart';
import '../../inline_edit/selected_text.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/projects.dart';
import '../../server/errors.dart';
import '../../recovery/keep_page.dart';
import '../../recovery/open_chapter.dart';
import '../../recovery/providers.dart';
import '../../scan/scan_context.dart';
import '../../scenes/providers.dart';
import '../../scenes/scene_view.dart';
import '../../server/dto/scenes.dart';
import '../../server/providers.dart';
import '../../chat/review/providers.dart';
import '../../server/dto/jobs.dart';
import '../../ui/lock_notice.dart';
import '../../ui/state_screen.dart';
import '../../veil/name_finder.dart';
import '../../wisp/access.dart';
import '../../wisp/critique.dart';
import '../veil/entity_screen.dart';
import '../wisp/critique/critique_report_screen.dart';
import '../wisp/line_edit_chapter_screen.dart';
import '../wisp/line_edit_sheet.dart';
import '../wisp/line_editing_page.dart';
import 'add_menu.dart';
import 'fab.dart';
import 'format_bar.dart';
import 'names_sweep.dart';
import 'notes_names_sheet.dart';
import 'providers.dart';
import 'recovery/chapter_versions_screen.dart';
import 'recovery/two_versions_notice.dart';
import 'room_alert.dart';
import 'scenes_sheet.dart';
import 'scrolled_from_top.dart';
import 'selection/selection_tray.dart';
import 'title_block.dart';

/// The air between the + and the bar under it.
const double _fabGap = 12;

/// Everything the tools occupy above the keyboard's top edge: the format
/// bar, then the + above it. The page keeps the caret clear of the WHOLE
/// band — a caret parked behind the + is a line the writer cannot see.
const double _toolsHeight = formatBarHeight + _fabGap + fabSize;

/// The air under the last line when the page is at rest, and the room the
/// dictation dock needs on top of it — the dock draws over the page's foot,
/// so the manuscript has to be able to scroll out from under it.
const double _pageFoot = 120;

/// The air the page leaves between the last line and whatever is covering the
/// foot when it follows the writing down. A line and a half: enough to read
/// the line as standing clear, not so much that it costs a screen of
/// manuscript on a page the keyboard has already cut down.
const double _tailAir = 48;

/// What the selection's tools are gated and counted under.
const String _inlineEditCapability = 'apparition.inline_edit';
const String _inlineEditQuota = 'inline_edit';
const String _inlineEditLabel = 'Inline edits';

/// One document, open: the page, its head, its tools, and the two owners
/// that outlive nothing but this widget — the text and its autosave.
///
/// Keyed by document id by the screen above, so a chapter switch is this
/// State disposing (its autosave flushes with its own ids) and a new one
/// mounting. A rename changes `filename` and nothing else.
///
/// Per-keystroke state never reaches `build`: the count, the tick and the
/// lit format buttons ride on listenables the chrome subscribes to itself.
///
/// The caret is the page's, and it is always drawn: the field holds focus for
/// as long as the chapter is open, and the keyboard going down is the field
/// going read-only — which closes the input connection without touching focus.
/// So a dismissed keyboard leaves the writer their place instead of nothing,
/// and a tap is what it always was: the caret lands where they tapped and the
/// keyboard comes back with it. Dictation runs over exactly that — the dock
/// does not lock the page, and the keyboard is welcome to be up with it.
///
/// The tools stay up with the caret rather than with the keyboard: a bar that
/// arrives and leaves has to do it against the keyboard's own slide, and it
/// never looks like one movement. Up always, it simply rides the inset.
class ChapterEditor extends ConsumerStatefulWidget {
  const ChapterEditor({
    super.key,
    required this.projectId,
    required this.documentId,
    required this.filename,
    required this.typography,
    this.landAt,
    required this.onBack,
    required this.onMenu,
    this.onDictate,
    this.onScan,
  });

  final String projectId;
  final String documentId;
  final String filename;
  final TypographyMode typography;

  /// A passage to open on (a search hit): selected and scrolled to, if it is
  /// still in the chapter. Otherwise the page opens at its head as usual.
  final PassageTarget? landAt;

  final VoidCallback onBack;

  /// This chapter's menu: rename it, its earlier versions, delete it.
  final ValueChanged<OpenChapter> onMenu;
  final CaptureLauncher? onDictate;
  final CaptureLauncher? onScan;

  @override
  ConsumerState<ChapterEditor> createState() => _ChapterEditorState();
}

class _ChapterEditorState extends ConsumerState<ChapterEditor> with WidgetsBindingObserver implements OpenChapter {
  /// The chapter's text, whole. What outlives a scene being open holds this
  /// one: the autosave, the captures, a restore.
  late final EditorController _editor = EditorController(typography: widget.typography);

  /// The text on the page: the chapter's, or one scene's slice of it. What
  /// belongs to the page (the caret, the selection's tools, the count) holds
  /// this one.
  late EditorController _page = _editor;
  SceneView? _scenes;

  /// A scene is being fetched, over the page it will replace.
  bool _openingScene = false;
  late InlineEdit _inlineEdit = _toolsFor(_editor);
  late final NamesSweep _names = NamesSweep(projectId: widget.projectId, documentId: widget.documentId);
  late final ProviderContainer _container;
  final ValueNotifier<int> _words = ValueNotifier(0);
  final ValueNotifier<FormatActive> _format = ValueNotifier((bold: false, italic: false));
  final ScrolledFromTop _scrolled = ScrolledFromTop();
  final ScrollController _scroll = ScrollController();
  final FocusNode _focus = FocusNode();
  final GlobalKey _pageKey = GlobalKey();

  Autosave? _autosave;
  DocumentKind _kind = DocumentKind.chapter;
  // Asks the server what a landed save earned; the server decides, this
  // shows. Made with the autosave and disposed with it.
  RewardClaimer? _rewards;
  // What it earned, struck one card at a time over the foot of the page.
  final RewardStrikes _strikes = RewardStrikes();
  ProviderSubscription<AsyncValue<DocumentDto>>? _docSub;

  /// The known name the caret or the selection stands on: the format bar's way
  /// to its dossier. Placing the caret asks; typing doesn't, so nothing in the
  /// bar comes and goes under someone writing a name.
  final ValueNotifier<BibleEntity?> _nameAtCaret = ValueNotifier(null);
  NameFinder _finder = NameFinder(const []);
  bool _loaded = false;
  Object? _loadError;

  /// The kind of answer the tray was last seen open on.
  Type? _traySeen;

  /// The keyboard is up and the field takes keystrokes. Its opposite is not
  /// "no caret" — the caret is drawn either way.
  bool _writing = false;

  /// What the last metrics change said, so a keyboard the app did not put
  /// down itself is noticed once.
  bool _keyboardUp = false;

  /// The page is following the foot of the chapter. Set by where the writer's
  /// own scroll came to rest, and by starting a dictation from the end; read
  /// when something grows the page under them.
  bool _stickToEnd = false;
  bool _menuOpen = false;

  /// The + put the keyboard down to open, so closing it with nothing chosen
  /// owes it back — the writer was mid-sentence and only looked.
  bool _menuTookKeyboard = false;
  String _seen = '';
  TextSelection _seenSelection = const TextSelection.collapsed(offset: -1);

  ChapterScenesKey get _scenesKey => (projectId: widget.projectId, documentId: widget.documentId);

  DocumentKey get _key => (projectId: widget.projectId, documentId: widget.documentId);

  @override
  void initState() {
    super.initState();
    // Taken now, not on first use: the chapter-switch flush lands after this
    // State is gone, when the context can no longer answer.
    _container = ProviderScope.containerOf(context, listen: false);
    WidgetsBinding.instance.addObserver(this);
    _page.textController.addListener(_onValue);
    _inlineEdit.addListener(_onInlineEdit);
    _scroll.addListener(_onScroll);
    dictationDockHeight.addListener(_onDock);
    ref.listenManual(bibleProvider(widget.projectId), (prev, next) {
      final entities = next.value?.entities;
      if (entities != null) _finder = NameFinder(entities);
    }, fireImmediately: true);
    _docSub = ref.listenManual(documentProvider(_key), (prev, next) {
      next.when(data: _load, error: (e, _) => setState(() => _loadError = e), loading: () {});
    }, fireImmediately: true);
  }

  @override
  void didUpdateWidget(ChapterEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _editor.typography = widget.typography;
    _page.typography = widget.typography;
  }

  void _load(DocumentDto doc) {
    if (_loaded) return;
    _loaded = true;
    // The read is done with: nothing re-reads the document under the typing.
    _docSub?.close();
    _docSub = null;
    final land = switch (widget.landAt) {
      final at? => locatePassage(doc.content, at),
      _ => null,
    };
    _kind = doc.summary.kind;
    _editor.setText(doc.content);
    if (land != null) {
      _editor.textController.selection = TextSelection(baseOffset: land.from, extentOffset: land.to);
    }
    _autosave = Autosave(
      projectId: widget.projectId,
      documentId: widget.documentId,
      text: _editor.textController,
      onSaved: _onSaved,
      onRestore: (content) {
        _scenes?.chapterReplaced();
        _editor.setText(content);
      },
      onSetAside: () => _tellOfTwo(phoneOnPage: false),
      journal: ref.read(draftJournalProvider),
      saveRestored: (content, baseVersion) => sendRestored(
        widget.projectId,
        widget.documentId,
        content,
        baseVersion: baseVersion,
        journal: _container.read(draftJournalProvider),
        canTell: () => mounted,
        onKept: () => _tellOfTwo(phoneOnPage: true),
      ),
    );
    final moveStart = ref.read(moveSceneStartProvider);
    _scenes = SceneView(
      chapter: _editor,
      held: () => _container.read(chapterScenesProvider(_scenesKey)).value,
      read: () => _container.refresh(chapterScenesProvider(_scenesKey).future),
      settle: () async => _autosave?.settle(),
      moveStart: (sceneId, {required start, required documentVersion}) =>
          moveStart(widget.projectId, sceneId, start: start, documentVersion: documentVersion),
    )..addListener(_onScenePage);
    _autosave!.loaded(doc);
    _rewards = RewardClaimer(
      onAwarded: (claim) {
        if (!mounted) return;
        for (final reward in claim.awarded) {
          _strikes.show(strikeFor(reward, claim));
        }
      },
    );
    if (_canSweep) unawaited(_names.scan());
    setState(() {});
    // The page opens with a caret rather than nothing: the field exists as of
    // this build, so focus is asked for once it is in the tree. Read-only, so
    // no keyboard comes with it — and no scroll either, since Flutter only
    // chases the caret for a field that can be typed into.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _keepCaret();
      if (land != null) _reveal(land.from);
    });
  }

  InlineEdit _toolsFor(EditorController page) => InlineEdit(
    projectId: widget.projectId,
    editor: page,
    calls: ref.read(inlineEditCallsProvider),
    explain: _explainRefusal,
    onSpent: () => _container.invalidate(quotaProvider),
  );

  /// Another part of the chapter is on the page: everything that belongs to
  /// the page moves to it. A scene opens at its head; the whole chapter opens
  /// where the author just was in it.
  void _onScenePage() {
    final scenes = _scenes;
    if (!mounted || scenes == null || identical(scenes.page, _page)) return;
    ContextMenuController.removeAny();
    _page.textController.removeListener(_onValue);
    _inlineEdit.dispose();
    _page = scenes.page..textController.addListener(_onValue);
    _inlineEdit = _toolsFor(_page)..addListener(_onInlineEdit);
    _traySeen = null;
    _nameAtCaret.value = null;
    _seen = _page.text;
    _seenSelection = _page.selection;
    _words.value = countWords(_seen);
    _syncFormat(_seen, _seenSelection);
    _stickToEnd = false;
    setState(() => _writing = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _keepCaret();
      if (!mounted || !_scroll.hasClients || !identical(scenes.page, _page)) return;
      scenes.scene == null ? _reveal(_page.caret) : _scroll.jumpTo(0);
    });
  }

  /// The chapter's scenes, and the part of it picked there.
  Future<void> _openScenes() async {
    _rest();
    final pick = await showScenesSheet(context, chapter: _title, scenes: _scenesKey, current: _scenes?.scene?.id);
    if (!mounted) return;
    switch (pick) {
      case WholeChapter():
        _scenes?.openWhole();
      case OneScene(:final id):
        await _openScene(id);
      case null:
        _keepCaret();
    }
  }

  Future<void> _openScene(String id) async {
    final scenes = _scenes;
    if (scenes == null || scenes.scene?.id == id) return;
    setState(() => _openingScene = true);
    try {
      final opened = await scenes.open(id);
      if (!mounted || opened) return;
      scenes.openWhole();
      unawaited(
        showRoomAlert(
          context,
          title: "That scene isn't there any more",
          message: 'The chapter has changed since it was cut into scenes, so it is open whole.',
        ),
      );
    } catch (e) {
      if (mounted) unawaited(showRoomAlert(context, title: "That scene couldn't be opened", message: messageFor(e)));
    } finally {
      if (mounted) setState(() => _openingScene = false);
    }
  }

  String get _title => widget.filename.replaceAll(RegExp(r'\.md$', caseSensitive: false), '');

  /// Scroll the page so [offset] sits a third of the way down. Flutter only
  /// chases the caret of a field that can be typed into, and this one is
  /// read-only until tapped, so the page is moved by hand.
  void _reveal(int offset) {
    final page = _pageKey.currentContext?.findRenderObject();
    final editable = page == null ? null : _findEditable(page);
    if (!mounted || editable == null || !_scroll.hasClients) return;
    final caret = editable.getLocalRectForCaret(TextPosition(offset: offset));
    final target = RenderAbstractViewport.of(editable).getOffsetToReveal(editable, 0.3, rect: caret).offset;
    _scroll.jumpTo(target.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  static RenderEditable? _findEditable(RenderObject node) {
    if (node is RenderEditable) return node;
    RenderEditable? found;
    node.visitChildren((child) => found ??= _findEditable(child));
    return found;
  }

  // Absent rather than padlocked when the plan has no sweep: an upsell parked
  // beside the author's own words every writing day is the thing to avoid.
  bool get _canSweep => ref.read(capabilityProvider('veil.name_scan')).granted;

  /// A write landed. The container rather than `ref`: this fires for the
  /// chapter-switch flush too, after this State is gone.
  void _onSaved(DocumentDto doc) {
    _scenes?.saved(doc);
    _container.invalidate(projectProvider(widget.projectId));
    _container.invalidate(projectWordCountProvider(widget.projectId));
    if (mounted && _canSweep) _names.scheduleRescan();
    // Only while the page is up: a flush after dispose has nowhere to show a
    // reward, and the next open claims it.
    if (mounted) _rewards?.saved();
  }

  @override
  String get text => _editor.text;

  @override
  bool get capturing => _editor.capturing;

  @override
  Future<void> settle() async => _autosave?.settle();

  /// This phone's words and another device's were both waiting to be the page.
  /// One of them is; the author is told where the other went.
  void _tellOfTwo({required bool phoneOnPage}) {
    // After the frame: the page may still be arriving.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _rest();
      final look = await showTwoVersionsNotice(context, kind: _kind, phoneOnPage: phoneOnPage);
      if (!look || !mounted) return;
      await openChapterVersions(
        context,
        projectId: widget.projectId,
        documentId: widget.documentId,
        kind: _kind,
        title: _title,
        open: this,
      );
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// The page goes to its head with the older text: that is what changed, and
  /// the place the author was in may not be in it.
  @override
  Future<void> restore(String content) async {
    await _autosave?.replace(
      content,
      keep: () => keepPage(
        widget.projectId,
        widget.documentId,
        kind: _kind,
        content: _editor.text,
        version: 0,
        journal: _container.read(draftJournalProvider),
      ),
    );
    if (!mounted) return;
    _stickToEnd = false;
    _page.textController.selection = const TextSelection.collapsed(offset: 0);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _onValue() {
    final value = _page.textController.value;
    final text = value.text;
    final typed = !identical(text, _seen) && text != _seen;
    if (typed) {
      _seen = text;
      _nameAtCaret.value = null;
      _words.value = countWords(text);
      _followEnd(value.selection, text);
    }
    if (value.selection != _seenSelection) {
      _seenSelection = value.selection;
      _syncFormat(text, value.selection);
      if (!typed) _syncName(text, value.selection);
    }
  }

  void _syncName(String text, TextSelection selection) {
    final granted = ref.read(capabilityProvider('mara.world_bible_manual')).granted;
    _nameAtCaret.value = granted && selection.isValid ? _finder.at(text, selection.start, selection.end) : null;
  }

  void _syncFormat(String text, TextSelection selection) {
    if (!selection.isValid) return;
    final range = (start: selection.start, end: selection.end);
    final next = (bold: isWrapped(text, range, InlineMarker.bold), italic: isWrapped(text, range, InlineMarker.italic));
    if (next != _format.value) _format.value = next;
  }

  /// Only a scroll the writer made themselves says where they want to be —
  /// the page's own follow ends at the foot every time, and would keep
  /// answering yes for them.
  void _onScroll() {
    _scrolled.onOffset(_scroll.offset);
    if (_scroll.position.userScrollDirection != ScrollDirection.idle) _stickToEnd = _restingAtEnd;
  }

  /// The dock opened, or grew by a notice: it takes the band the last line was
  /// resting in, and the page's foot grew to match. A page that was following
  /// the end follows it again, so the words keep landing in sight of the
  /// writer rather than behind the dock.
  void _onDock() {
    if (_stickToEnd) _followFoot();
  }

  /// Words reaching the end of the chapter keep the end in view: the page grew
  /// by a line, so it follows that line down, the way a chat does. Only from
  /// the end — a writer working in the middle of the chapter keeps the view
  /// they chose.
  ///
  /// Typing always follows, because the writer is watching the words they are
  /// making. Words that land on their own — a dictated chunk, the paragraph
  /// pass — follow only a page that was already resting at the end, so
  /// scrolling up to read mid-session is not undone by the next chunk.
  void _followEnd(TextSelection selection, String text) {
    if (!_atTextEnd(selection, text)) return;
    if (!_writing && !_stickToEnd) return;
    _followFoot();
  }

  /// The caret is past the last word of the chapter. Trailing blank lines
  /// still count: a chapter that keeps one — most imported ones do — would
  /// otherwise never be written at "the end" at all.
  bool _atTextEnd(TextSelection selection, String text) {
    if (!selection.isCollapsed || selection.baseOffset < 0) return false;
    for (var i = text.length; i > selection.baseOffset; i--) {
      final c = text.codeUnitAt(i - 1);
      if (c != 0x20 && c != 0x0A && c != 0x0D && c != 0x09) return false;
    }
    return true;
  }

  /// Ride the page down to its foot, after the frame: the line that just
  /// arrived is laid out by then, and the foot it pushed down is what the page
  /// is being asked to reach.
  void _followFoot() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      final foot = _pageFoot + dictationDockHeight.value;
      final target = (end - (foot - _tailRoom(MediaQuery.paddingOf(context).bottom))).clamp(0.0, end);
      final gap = target - _scroll.offset;
      // Already there, or past it: the writer scrolled further down than the
      // page would have, and that is theirs to keep.
      if (gap <= 0.5) return;
      // A line or two is the page keeping pace with the writing, and it goes
      // at once — an animation the next word restarts never arrives. A longer
      // way is a chunk landing or the dock opening, and rides.
      if (gap <= 96) {
        _scroll.jumpTo(target);
      } else {
        unawaited(_scroll.animateTo(target, duration: DsMotion.duration, curve: Curves.easeOut));
      }
    });
  }

  /// The page is sitting at the foot of the chapter, give or take a line.
  bool get _restingAtEnd => _scroll.hasClients && _scroll.offset >= _scroll.position.maxScrollExtent - 32;

  /// How much of the page's foot the writer must keep: the band at the bottom
  /// is spoken for — by the + at rest, by the dock while a session runs — and
  /// the last line wants to sit just clear of it. Scrolling the whole foot
  /// into view instead is what puts one line at the top of the screen with
  /// everything else empty under it.
  ///
  /// The dock covers less of the PAGE than it is tall: the page ends at the
  /// format bar, and both of them carry the safe area under it.
  double _tailRoom(double bottomPad) {
    final dock = dictationDockHeight.value;
    final covered = dock > 0 ? dock - formatBarHeight - bottomPad : fabSize + _fabGap;
    return covered + _tailAir;
  }

  /// The keyboard moved. The one case that matters is it going down without
  /// the page asking — Android's back button, the IME's own hide key: Flutter
  /// is not told, so the field would sit there editable under no keyboard.
  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final up = View.of(context).viewInsets.bottom > 0;
    if (up == _keyboardUp) return;
    _keyboardUp = up;
    if (!up && _writing) setState(() => _writing = false);
  }

  /// Put the keyboard down and keep the place: read-only closes the input
  /// connection, which is what dismisses the keyboard, and leaves focus — and
  /// so the caret — alone.
  void _rest() {
    if (_writing) setState(() => _writing = false);
    _keepCaret();
  }

  /// Take the keyboard up. A tap on the page asks for this, after the field
  /// has put the caret where the tap landed — so the writer aims with the same
  /// gesture they always did, and the keyboard follows it.
  void _write() {
    if (!_writing) setState(() => _writing = true);
    _focus.requestFocus();
  }

  /// The caret is the page's, not a route's: a sheet or a viewfinder that took
  /// focus gives it back when it goes. Read-only, so this never raises the
  /// keyboard on its own.
  void _keepCaret() {
    if (mounted && !_focus.hasFocus) _focus.requestFocus();
  }

  void _applyFormat(InlineMarker marker) {
    final selection = _page.selection;
    if (!selection.isValid) return;
    final result = toggleInline(_page.text, (start: selection.start, end: selection.end), marker);
    _page.textController.value = TextEditingValue(
      text: result.text,
      selection: TextSelection(baseOffset: result.start, extentOffset: result.end),
    );
  }

  /// One of the selection's tools was pressed. Paid in credits on every plan,
  /// so a spent week is said before the call where it is already known.
  void _useTool(InlineEditKind kind) {
    final gate = ref.read(capabilityProvider(_inlineEditCapability));
    if (!gate.granted) return explainLock(context, gate, _inlineEditLabel);
    final snapshot = ref.read(quotaProvider).value;
    final line = snapshot?.lineFor(_inlineEditQuota);
    if (line != null && !line.unlimited && line.remaining == 0) {
      return reportQuotaSpent(_inlineEditQuota, snapshot: snapshot);
    }
    _inlineEdit.ask(kind);
  }

  bool _explainRefusal(Object error) {
    if (reportQuotaRefusal(error)) return true;
    if (error is! ServerError || error.code != 'plan_insufficient') return false;
    final denial = error.denial;
    if (denial == null || !mounted) return false;
    explainDenial(context, denial, _inlineEditLabel);
    return true;
  }

  /// The tray opens over the page's foot, which may be where the selection
  /// is: bring its end back into view.
  void _onInlineEdit() {
    final open = _inlineEdit.answer?.runtimeType;
    if (open == _traySeen) return;
    _traySeen = open;
    if (open == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final page = _pageKey.currentContext?.findRenderObject();
      final editable = page == null ? null : _findEditable(page);
      final selection = _page.selection;
      if (!mounted || editable == null || !_scroll.hasClients || !selection.isValid) return;
      final caret = editable.getLocalRectForCaret(TextPosition(offset: selection.end));
      final clear = Rect.fromLTRB(caret.left, caret.top, caret.right, caret.bottom + 12);
      final target = RenderAbstractViewport.of(editable).getOffsetToReveal(editable, 1, rect: clear).offset;
      if (target <= _scroll.offset) return;
      final to = target.clamp(0.0, _scroll.position.maxScrollExtent);
      unawaited(_scroll.animateTo(to, duration: DsMotion.duration, curve: Curves.easeOut));
    });
  }

  /// Android's own menu was up over a selection that is gone.
  void _pick(Rewrite rewrite) {
    ContextMenuController.removeAny();
    _inlineEdit.pick(rewrite);
  }

  /// Opens a capture surface. The keyboard goes down for it — a session opens
  /// on the waveform or the viewfinder, not on a keyboard nobody asked for.
  ///
  /// [overPage] is dictation: its dock runs over this page rather than taking
  /// the screen, so a writer who had the keyboard up when they reached for it
  /// keeps it, and types beside the words landing. The + menu put the keyboard
  /// down to open, so it answers for the reach that went through it.
  Future<void> _capture(CaptureLauncher launcher, {bool overPage = false}) async {
    final keepKeyboard = overPage && (_writing || _menuTookKeyboard);
    // The launcher gets the chapter, never a scene's slice: words still on their
    // way must land where they were said after the author opens another scene.
    // Dictating from the end of the page is asking to watch it grow, even
    // from a page parked at the top: the words land out of sight otherwise.
    if (overPage && _page.caret == _page.text.length) _stickToEnd = true;
    _menuTookKeyboard = false;
    setState(() => _menuOpen = false);
    if (!keepKeyboard) _rest();
    // The scan review names the chapter it inserts into; the flow reads it
    // from this registry rather than from the editor.
    ScanContext.chapterTitle = _title;
    // Not awaited yet: a dictation resolves when its dock closes, and the dock
    // is in the tree as of this call — so the keyboard rises to meet it rather
    // than a whole session later.
    final running = launcher(context, _editor);
    if (keepKeyboard) _write();
    await running;
    // Dictation resolves when its dock closes, which is a whole session later:
    // if the writer took the keyboard up in the middle of it, they are still
    // typing, and only a lost caret needs putting back.
    _keepCaret();
  }

  /// The names sheet: the chapter's list, or on one name ([start]) when it was
  /// the text that asked. That is a look in the middle of a sentence, so the
  /// keyboard it took comes back with the page.
  Future<void> _openNames([BibleEntity? start]) async {
    final keyboardBack = start != null && _writing;
    final chapters = critiqueChapters(ref.read(projectProvider(widget.projectId)).value?.chapters ?? const []);
    final index = chapters.indexWhere((c) => c.id == widget.documentId);
    final critique = index < 0
        ? null
        : (projectId: widget.projectId, analysis: chapterCritiqueAnalysis, chapter: widget.documentId);
    _menuTookKeyboard = false;
    setState(() => _menuOpen = false);
    _rest();
    final exit = await NotesNamesSheet.show(
      context,
      projectId: widget.projectId,
      documentId: widget.documentId,
      filename: widget.filename,
      candidates: _names.candidates,
      filing: _names.filing,
      onAccept: (c) => _file(c, hidden: false),
      onDecline: (c) => _file(c, hidden: true),
      critique: critique,
      text: () => _editor.text,
      start: start,
    );
    if (!mounted) return;
    switch (exit) {
      case ToPassage(:final quote):
        // The keyboard stays down: it would come up over the passage.
        _keepCaret();
        return _showPassage(quote);
      case ToCritique() when critique != null:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CritiqueReportScreen(critique: critique, title: chapterTitle(widget.filename, index).label),
          ),
        );
        if (!mounted) return;
      case ToVeil(:final entity):
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntityScreen(entityKey: entity.key)));
        if (!mounted) return;
        // The card may have been renamed, written on or hidden in there.
        ref
          ..invalidate(bibleProvider(widget.projectId))
          ..invalidate(dossiersProvider(widget.projectId));
      case _:
    }
    keyboardBack ? _write() : _keepCaret();
  }

  /// Select [quote] and bring it into view, opening the chapter whole when it
  /// is in another scene than the open one. The comments only offer passages
  /// that are in the chapter, but a dictation can land words behind the sheet.
  Future<void> _showPassage(String quote) async {
    final range = findQuoteRange(_editor.text, quote);
    if (range == null) {
      return showRoomAlert(
        context,
        title: "That passage isn't here any more",
        message: 'The chapter has changed since the critique read it.',
      );
    }
    final passage = _editor.text.substring(range.from, range.to);
    var at = _scenes?.scene == null ? range.from : _page.text.indexOf(passage);
    if (at < 0) {
      _scenes?.openWhole();
      at = range.from;
    }
    _stickToEnd = false;
    _page.textController.selection = TextSelection(baseOffset: at, extentOffset: at + passage.length);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(at));
  }

  /// This document's line edit, from the + menu: the notes on Wisp's page
  /// when a pass is running or has left some — the phone rules on them there,
  /// over the text — else the sheet that starts one, and then that page, so
  /// Run lands on the pass rather than back on the chapter.
  Future<void> _openLineEdit(DocumentSummary doc, JobSnapshot? pass) async {
    _menuTookKeyboard = false;
    setState(() => _menuOpen = false);
    _rest();
    final underway = (pass?.isRunning ?? false) || (waitingNotes(pass) ?? 0) > 0;
    if (!underway && !await showLineEditSheet(context, projectId: widget.projectId, chapter: doc)) return;
    if (!mounted) return;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LineEditChapterScreen(projectId: widget.projectId, chapter: doc),
        ),
      ),
    );
  }

  Future<void> _file(NameCandidate candidate, {required bool hidden}) async {
    try {
      await _names.file(candidate, hidden: hidden);
      // The write answers with the bible, but not with the new name placed IN
      // a chapter: its references come from the read that owns them.
      _container.invalidate(bibleProvider(widget.projectId));
    } catch (e) {
      if (mounted) unawaited(showRoomAlert(context, title: 'Could not file that name', message: messageFor(e)));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _docSub?.close();
    // The autosave flushes on dispose and the flush outlives it; the
    // controller it reads from has to go AFTER that read.
    _autosave?.dispose();
    _rewards?.dispose();
    _rewards = null;
    _strikes.dispose();
    _names.dispose();
    dictationDockHeight.removeListener(_onDock);
    _focus.dispose();
    _scroll.dispose();
    _scrolled.dispose();
    _words.dispose();
    _format.dispose();
    _nameAtCaret.dispose();
    _inlineEdit.dispose();
    _scenes?.dispose();
    _editor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      final error = _loadError;
      return error != null
          ? StateScreen(message: messageFor(error))
          : const StateScreen(spinner: true, message: 'Loading chapter…');
    }

    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final scenes = ref.watch(chapterScenesProvider(_scenesKey)).value ?? const <Scene>[];
    final open = _scenes!.scene;
    // Its name as it is now: the server names scenes while they are open.
    final title = open == null ? _title : (scenes.where((s) => s.id == open.id).firstOrNull ?? open).label;
    void back() => open == null ? widget.onBack() : _scenes!.openWhole();
    final canSweep = ref.watch(capabilityProvider('veil.name_scan')).granted;
    final dictate = widget.onDictate;
    final scan = widget.onScan;
    // Watched while the page is up, not only while the + is open: the row's
    // hint and where it leads have to be right on the first press.
    final pass = ref.watch(editPassJobProvider((projectId: widget.projectId, subject: widget.documentId))).value;
    final project = ref.watch(projectProvider(widget.projectId)).value;
    final doc = project == null
        ? null
        : [...chaptersInTree(project.chapters), ...project.notes].where((d) => d.id == widget.documentId).firstOrNull;
    // A pass that found nothing has nothing to review: the row offers another.
    final notes = switch (waitingNotes(pass)) {
      final n? when n > 0 => n,
      _ => null,
    };
    final lineEditHint = (pass?.isRunning ?? false)
        ? 'running…'
        : notes != null
        ? '$notes ${notes == 1 ? 'note' : 'notes'} waiting'
        : 'craft notes, plus the proofread';

    final chapter = Stack(
      fit: StackFit.expand,
      children: [
        Column(
          children: [
            TitleBlock(
              title: title,
              words: _words,
              saved: _autosave!.saved,
              collapsed: _scrolled,
              onBack: back,
              backLabel: open == null ? 'Back to the chapters' : 'Back to the whole chapter',
              onMenu: () => widget.onMenu(this),
              scenes: scenes.length,
              onScenes: _openScenes,
            ),
            Expanded(
              child: Stack(
                children: [
                  // The dictation dock sits over the page's foot; the page
                  // grows by its height so the insertion point stays visible.
                  ValueListenableBuilder<double>(
                    valueListenable: dictationDockHeight,
                    builder: (context, dock, _) => _Page(
                      key: _pageKey,
                      editor: _page,
                      focus: _focus,
                      scroll: _scroll,
                      writing: _writing,
                      onWrite: _write,
                      bottomPadding: _pageFoot + dock,
                    ),
                  ),
                  if (!_menuOpen)
                    Positioned(
                      right: 20,
                      bottom: _fabGap,
                      // An answer takes the foot of the page while it is open.
                      child: HiddenByTray(
                        edit: _inlineEdit,
                        child: ValueListenableBuilder<List<NameCandidate>>(
                          valueListenable: _names.candidates,
                          builder: (context, candidates, _) => Fab(
                            semanticLabel: 'Add to this chapter',
                            attention: canSweep && candidates.isNotEmpty,
                            onPressed: () {
                              _menuTookKeyboard = _writing;
                              _rest();
                              setState(() => _menuOpen = true);
                            },
                          ),
                        ),
                      ),
                    ),
                  // A reward, hung from the head of the page under the title
                  // block: a word mark arrives while the author is writing,
                  // and the caret is never up here. A cat gets the full card
                  // — it is the thing being given, and it is worth the room.
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 12,
                    child: ListenableBuilder(
                      listenable: _strikes,
                      builder: (context, _) {
                        final shown = _strikes.current;
                        if (shown == null) return const SizedBox.shrink();
                        return RewardStrikeCard(
                          key: ValueKey(shown.id),
                          strike: shown.strike,
                          compact: shown.strike.cat == null,
                          leaving: shown.leaving,
                          onDismiss: _strikes.dismiss,
                          onGone: () => _strikes.gone(shown.id),
                        );
                      },
                    ),
                  ),
                  if (_openingScene)
                    const Positioned.fill(child: StateScreen(spinner: true, message: 'Opening the scene…')),
                ],
              ),
            ),
            // Drawn through a dictation too, though the dock covers it: the
            // dock is the same panel at the same edge, and a bar that left for
            // the session would move the page's foot twice for nothing.
            SelectionTray(edit: _inlineEdit, onPick: _pick),
            FormatBar(
              active: _format,
              words: _words,
              bottomInset: bottomPad,
              onBold: () => _applyFormat(InlineMarker.bold),
              onItalic: () => _applyFormat(InlineMarker.italic),
              name: _nameAtCaret,
              onName: _openNames,
              tools: _inlineEdit.offers,
              onTool: _useTool,
              toolsLocked: !ref.watch(capabilityProvider(_inlineEditCapability)).granted,
            ),
          ],
        ),
        if (_menuOpen)
          ValueListenableBuilder<List<NameCandidate>>(
            valueListenable: _names.candidates,
            builder: (context, candidates, _) => AddMenu(
              // Where the + rests: over the bar, which carries the safe area.
              fabBottom: formatBarHeight + bottomPad + _fabGap,
              newNames: canSweep ? [for (final c in candidates) c.name] : const [],
              onNames: _openNames,
              onPhoto: scan == null || _editor.capturing ? null : () => _capture(scan),
              onRecord: dictate == null || _editor.capturing ? null : () => _capture(dictate, overPage: true),
              lineEditHint: lineEditHint,
              onLineEdit: doc == null ? null : () => _openLineEdit(doc, pass),
              onClose: () {
                setState(() => _menuOpen = false);
                if (_menuTookKeyboard) {
                  _menuTookKeyboard = false;
                  _write();
                }
              },
            ),
          ),
      ],
    );
    // Android's back is the corner's: from a scene, the chapter it is part of.
    return PopScope(
      canPop: open == null,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        _menuOpen ? setState(() => _menuOpen = false) : back();
      },
      child: chapter,
    );
  }
}

/// The manuscript page: one field in the manuscript's face, at the system's
/// own prose step. Scrolls as a whole so the caret is kept clear of the tools
/// above the keyboard; the field itself never scrolls.
///
/// Read-only is how the page holds the keyboard down, so the field asks for
/// the caret to be drawn either way (Flutter's default would take it away with
/// the keyboard). Read-only still moves the caret to a tap and still selects —
/// it only refuses the IME — so the page hands the tap on to [onWrite], and
/// the keyboard arrives at the place the tap just chose.
class _Page extends StatelessWidget {
  const _Page({
    super.key,
    required this.editor,
    required this.focus,
    required this.scroll,
    required this.writing,
    required this.onWrite,
    required this.bottomPadding,
  });
  final EditorController editor;
  final FocusNode focus;
  final ScrollController scroll;
  final bool writing;

  /// The page was tapped: the caret is already there, the keyboard is wanted.
  final VoidCallback onWrite;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(top: 8),
          sliver: SliverToBoxAdapter(
            child: TextField(
              // A field per text: its undo history is that text's alone.
              key: ObjectKey(editor),
              controller: editor.textController,
              focusNode: focus,
              readOnly: !writing,
              showCursor: true,
              // Runs after the field has placed the caret, so the keyboard
              // comes up at the tap rather than at the old position.
              onTap: onWrite,
              inputFormatters: [editor.inputFormatter],
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              autocorrect: true,
              enableSuggestions: true,
              cursorColor: Ds.accent,
              // The whole band above the keyboard, so a caret never parks
              // behind the +.
              scrollPadding: const EdgeInsets.only(top: 8, bottom: _toolsHeight + 12),
              style: TextStyle(
                fontFamily: DsFonts.manuscript,
                fontSize: DsText.prose.size,
                height: DsText.prose.height,
                color: Ds.ink,
                leadingDistribution: TextLeadingDistribution.even,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                hintText: 'Start writing…',
                hintStyle: TextStyle(
                  fontFamily: DsFonts.manuscript,
                  fontSize: DsText.prose.size,
                  height: DsText.prose.height,
                  color: Ds.faint,
                ),
              ),
            ),
          ),
        ),
        // The blank foot of the page is still the page: a tap there puts the
        // caret at the end, as it does on paper. It fills the viewport under a
        // short chapter — sized to the padding alone, the screen below it was
        // dead to a tap.
        SliverFillRemaining(
          hasScrollBody: false,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              final end = editor.text.length;
              editor.textController.selection = TextSelection.collapsed(offset: end);
              onWrite();
            },
            child: SizedBox(height: bottomPadding),
          ),
        ),
      ],
    );
  }
}

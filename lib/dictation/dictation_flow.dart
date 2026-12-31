import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../access/capability.dart';
import '../access/quota_refusals.dart';
import '../ds/tokens.dart';
import '../editor/editor_controller.dart';
import '../screens/project/project_root.dart';
import '../server/dto/billing.dart';
import '../server/errors.dart';
import '../server/providers.dart';
import '../ui/lock_notice.dart';
import '../ui/notice_modal.dart';
import 'anchor.dart';
import 'dock/record_dock.dart';
import 'paragraph_pass.dart';
import 'session.dart';
import 'transcribe.dart';

// The entry point the editor's mic button calls (a `CaptureLauncher`).
//
// Opens the dock as an overlay pinned above the keyboard inset, takes the
// insertion point from the caret, runs the recorder, and lands every
// transcript at that point — mapped through whatever else changes the text —
// with the join and typography rules of the RN app (anchor.dart). Resolves
// when the dock closes; words still on their way keep landing after that, at
// the point, and the session is disposed once the last one has.
//
// The editor is NOT locked for the session. The writer keeps their caret, can
// move it, and can take the keyboard up and type while the words land: the
// anchor maps their edits and the paragraph pass lets their words win. The
// session flag only keeps a SECOND capture from starting on this editor.

/// The takes still landing words, each with what ends it.
final Set<Future<void> Function()> _takes = {};

/// Close any dictation that is running and wait for its last words to land.
Future<void> endDictation() => Future.wait([for (final end in _takes.toList()) end()]).timeout(
  const Duration(seconds: 60),
  onTimeout: () => throw StateError('Dictation is still being written down. Try again in a moment.'),
);

Future<void> startDictation(BuildContext context, EditorController editor) async {
  if (editor.capturing) return;
  // Every plan since 2026-10-14 (free on fifteen minutes, ever), so this is
  // the fence for a plan that loses it again: told at the tap, like the
  // minutes spent below, rather than by the first chunk's refusal.
  final access = ProviderScope.containerOf(context, listen: false).read(capabilityProvider('apparition.dictation'));
  if (!access.granted) {
    explainLock(context, access, 'Dictation');
    return;
  }
  // Held across the quota read, so a second tap cannot start a second take.
  editor.capturing = true;
  final container = ProviderScope.containerOf(context, listen: false);
  final projectId = ProjectScope.of(context);
  final overlay = Overlay.of(context, rootOverlay: true);

  // The dictation left is read at the tap, not found at the first refused
  // chunk: a writer with none left gets the notice instead of a dock that
  // records words it cannot land.
  final quota = await _readQuota(container);
  final left = quota?.feature(_feature);
  final remaining = left == null || left.unlimited ? null : left.remaining;
  if (remaining != null && remaining <= 0) {
    editor.capturing = false;
    reportQuotaSpent(_feature, snapshot: quota);
    return;
  }
  if (!context.mounted) {
    editor.capturing = false;
    return;
  }

  final anchor = DictationAnchor(editor)..open();
  final paragraphs = ParagraphPass(
    editor,
    (paragraph, {required finished}) => cleanDictatedParagraph(paragraph, finished: finished, projectId: projectId),
  );

  late final DictationSession session;
  late final OverlayEntry entry;
  final closed = Completer<void>();

  Future<void> close() async {
    if (closed.isCompleted) return;
    closed.complete();
    entry.remove();
    editor.capturing = false;
    await session.stop();
  }

  session = DictationSession(
    projectId: projectId,
    onTranscript: (chunk) {
      paragraphs.beforeLanding(anchor.landingPoint);
      final landed = anchor.insertDictation(chunk);
      if (landed != null) paragraphs.afterLanding(landed.insert, landed.point);
    },
    onSettled: () => paragraphs.finish(anchor.landingPoint),
    previousText: anchor.textBeforeDictation,
    // The take reached the allowance's line and its last chunk has landed: close
    // the dock, then the notice — read fresh, so it shows it spent.
    onQuotaSpent: () {
      unawaited(close());
      unawaited(_readQuota(container).then((q) => reportQuotaSpent(_feature, snapshot: q)));
    },
    // A plan or quota refusal refuses every chunk: close the dock and say so once.
    onRefused: (ServerError e) {
      unawaited(close());
      if (reportQuotaRefusal(e)) return;
      if (context.mounted) {
        unawaited(
          showNoticeModal(context, eyebrow: 'Dictation', title: messageFor(e), action: 'OK', children: const []),
        );
      }
    },
  );

  session.meterQuota(remaining);

  entry = OverlayEntry(
    builder: (context) => _DockHost(
      child: RecordDock(session: session, onDone: () => unawaited(close())),
    ),
  );
  overlay.insert(entry);

  Future<void> end() async {
    await close();
    await session.drained;
    await paragraphs.idle;
  }

  _takes.add(end);

  await session.start();
  await closed.future;

  // The last paragraph's finished pass is asked for as the session settles,
  // so it is still in flight here: the anchor maps its edit like any other.
  unawaited(
    session.drained.then((_) => paragraphs.idle).whenComplete(() {
      _takes.remove(end);
      paragraphs.dispose();
      anchor.dispose();
      session.dispose();
    }),
  );
}

const _feature = 'dictation';

/// A fresh quota read, or null when it cannot be had — the take then runs
/// unmetered and the server's refusal is the backstop.
Future<QuotaSnapshot?> _readQuota(ProviderContainer container) async {
  try {
    container.invalidate(quotaProvider);
    return await container.read(quotaProvider.future).timeout(const Duration(seconds: 5));
  } catch (e) {
    debugPrint('[dictation] quota read failed — recording unmetered: $e');
    return null;
  }
}

/// Pins the dock to the bottom of the screen, above the keyboard when one is
/// up — tapping into the text raises it, and a dock under the keyboard would
/// take the waveform, the clock and Done with it. Arrives on the house's
/// screen-in fade.
class _DockHost extends StatelessWidget {
  const _DockHost({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: inset,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: DsMotion.screenIn,
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * 24), child: child),
        ),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}

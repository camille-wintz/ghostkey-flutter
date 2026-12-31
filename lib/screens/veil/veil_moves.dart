import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../purchases/plans_link.dart';
import '../../server/dto/bible.dart';
import '../../server/errors.dart';
import '../../ui/notice_modal.dart';
import '../../veil/entity_writes.dart';
import '../../veil/world_bible_run.dart';

// What Veil's front page and a kind's own page both do to the bible.

/// The capability that governs running the extraction. Adding and reading by
/// hand are never gated here; the server gates them at basic anyway.
const String generateCapability = 'mara.world_bible_generate';

/// Read the book for its world. Access first, then the run — the order the
/// server checks in startJob, so an author who may not run this at all is
/// told that.
void startBibleRun(BuildContext context, WidgetRef ref, String projectId, {bool force = false}) {
  final generate = ref.read(capabilityProvider(generateCapability));
  if (!generate.granted) {
    _explainLock(context, generate);
    return;
  }
  unawaited(ref.read(worldBibleRunProvider(projectId).notifier).start(force: force));
}

/// Bring a card back from the hidden pile, or say why it stayed there.
Future<void> unhideEntity(BuildContext context, WidgetRef ref, String projectId, BibleEntity entity) async {
  try {
    await editEntity(ref, projectId, entity.id, hidden: false);
  } catch (e) {
    if (!context.mounted) return;
    unawaited(
      showNoticeModal(
        context,
        eyebrow: 'Veil',
        title: 'That did not save',
        action: 'Got it',
        children: [NoticeText(messageFor(e))],
      ),
    );
  }
}

/// What a locked Generate says when tapped: which plan opens it, and the way
/// to it.
void _explainLock(BuildContext context, CapabilityState state) {
  final plan = state.requiredPlan != null ? planName(state.requiredPlan!) : null;
  final what = state.label ?? 'Generating the world bible';
  showNoticeModal(
    context,
    eyebrow: 'Not on your plan',
    title: plan != null ? '$what is part of $plan' : '$what is part of a higher plan',
    action: 'Got it',
    children: [
      NoticeText(
        plan != null
            ? '$plan and the plans above it can read the manuscript for its characters, places and terms. Reading a bible that already exists works on every plan.'
            : 'A higher plan can read the manuscript for its characters, places and terms. Reading a bible that already exists works on every plan.',
      ),
      const PlansLink(),
    ],
  );
}

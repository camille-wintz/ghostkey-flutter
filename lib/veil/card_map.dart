import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../corkboard/providers.dart';
import '../server/dto/bible.dart';
import '../server/jobs/job_run.dart';

/// Whether this kind of card is explained by a mind map: a magic system is
/// understood by how its parts bear on each other. The server draws one for
/// these kinds only (ghostkey-server `lib/card-map`).
bool hasMindMap(BibleEntityType type) => type == BibleEntityType.magic;

typedef CardMapKey = ({String projectId, String entityId});

/// The `card_map` job for one card. The app never starts it: the server does,
/// when the card's interview ends.
class CardMapRun extends JobRun {
  CardMapRun(CardMapKey k) : super((projectId: k.projectId, kind: 'card_map', subject: k.entityId));

  /// How long the server may take to start the job once the interview is over.
  static const _startsWithin = Duration(seconds: 2);

  @override
  Duration get patience => const Duration(minutes: 10);

  /// The card's interview has closed: a map may be drawn already, or be under
  /// way.
  Future<void> lookAgain() async {
    await Future<void>.delayed(_startsWithin);
    if (!ref.mounted || state.running) return;
    ref.invalidate(boardsProvider(key.projectId));
    ref.invalidateSelf();
  }

  @override
  void onLanded() => ref.invalidate(boardsProvider(key.projectId));
}

final cardMapRunProvider = NotifierProvider.autoDispose.family<CardMapRun, JobRunState, CardMapKey>(CardMapRun.new);

/// The board that is this card's mind map, or null while there is none.
/// Watching it also waits for one being drawn.
final cardBoardProvider = Provider.autoDispose.family<String?, CardMapKey>((ref, key) {
  ref.listen(cardMapRunProvider(key), (_, _) {});
  final boards = ref.watch(boardsProvider(key.projectId)).value;
  return boards?.where((b) => b.entityId == key.entityId).firstOrNull?.id;
});

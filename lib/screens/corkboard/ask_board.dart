import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/quota_refusals.dart';
import '../../chat/providers.dart';
import '../../chat/quota_feature.dart';
import '../../corkboard/ask.dart';
import '../../rooms/rooms.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../ui/lock_notice.dart';
import '../../ui/notice_modal.dart';
import '../phantom/phantom_screen.dart';

/// Ask the board [question]: a research conversation, opened with it sent.
/// Gated as the chat is, its room and then its allowance. True once the
/// question was taken, so its field lets the words go.
///
/// A book with nothing in it is talked about in the chat's plot interview,
/// whatever the conversation was made for (the server's `prepare.ts`), so its
/// question goes to [onEmptyBook] instead: research reads no manuscript.
Future<bool> askBoard(
  BuildContext context,
  WidgetRef ref, {
  required String projectId,
  required String question,
  required void Function(String question) onEmptyBook,
}) async {
  final navigator = Navigator.of(context);
  try {
    final chats = await ref.refresh(chatSessionsProvider(projectId).future);
    if (!context.mounted) return false;
    if (chats.emptyBook) {
      onEmptyBook(question);
      return false;
    }
    final chat = ref.read(capabilityProvider(roomFor(RoomKey.phantom).capability));
    if (!chat.granted) {
      explainLock(context, chat, roomFor(RoomKey.phantom).title);
      return false;
    }
    final snapshot = ref.read(quotaProvider).value;
    final quota = chatQuotaFor(snapshot);
    if (quota.exhausted) {
      reportQuotaSpent(quota.feature, snapshot: snapshot);
      return false;
    }
    final arrival = await askTheBoard(projectId, question);
    if (!context.mounted) return false;
    ref.invalidate(chatSessionsProvider(projectId));
    unawaited(navigator.pushNamed(PhantomScreen.route, arguments: arrival));
    return true;
  } catch (e) {
    if (reportQuotaRefusal(e) || !context.mounted) return false;
    await showNoticeModal(
      context,
      eyebrow: 'Ouija Board',
      title: "Couldn't ask the board.",
      action: 'OK',
      children: [NoticeText('Check your connection and try again. ${messageFor(e)}')],
    );
    return false;
  }
}

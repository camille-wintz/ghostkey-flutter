import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/chat.dart';
import '../../../server/dto/maps.dart';
import '../../../ui/room_title_bar.dart';
import '../../ectoplasm/map_screen.dart';
import '../../mara/chapters/chapters_view.dart';
import 'batch_review.dart';
import 'board_review.dart';
import 'chapter_review.dart';
import 'image_review.dart';
import 'outline_review.dart';
import 'review_button.dart';
import 'work_plan_review.dart';

/// What a conversation's tools opened, as a page pushed over the chat: a
/// board, the outline, the chapters — Mara's own pages — a chapter's line
/// edits to rule on, a picture from the library, or a work plan. A map is
/// Ectoplasm's own page, which is a whole screen already.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key, required this.projectId, required this.view});
  final String projectId;
  final ChatView view;

  @override
  Widget build(BuildContext context) => view.kind == ChatViewKind.map
      ? MapScreen(
          projectId: projectId,
          summary: MapSummary(id: view.id!, name: reviewTitle(view), updatedAt: ''),
        )
      : _page(context);

  Widget _page(BuildContext context) => Scaffold(
    backgroundColor: Ds.void_,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          RoomTitleBar(title: reviewTitle(view), onBack: () => Navigator.of(context).pop()),
          Expanded(
            child: switch (view.kind) {
              ChatViewKind.board => BoardReview(projectId: projectId, boardId: view.id!),
              ChatViewKind.outline => OutlineReview(projectId: projectId),
              ChatViewKind.chapter => ChapterReview(projectId: projectId, documentId: view.id!),
              ChatViewKind.chapters => ChaptersView(projectId: projectId),
              ChatViewKind.image => ImageReview(projectId: projectId, itemId: view.id!, headerTitle: reviewTitle(view)),
              ChatViewKind.workPlan => WorkPlanReview(projectId: projectId, planId: view.id!),
              ChatViewKind.batch => BatchReview(projectId: projectId, batchId: view.id!),
              // The map is drawn above; the others have no page here (`canReview`).
              ChatViewKind.map ||
              ChatViewKind.ad ||
              ChatViewKind.brand ||
              ChatViewKind.illusion => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    ),
  );
}

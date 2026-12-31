import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/drafts.dart';
import '../server/projects/drafts.dart';

/// The book's drafts, read each time their page opens.
final projectDraftsProvider = FutureProvider.autoDispose.family<List<BookDraft>, String>(
  (ref, projectId) => listDrafts(projectId),
);

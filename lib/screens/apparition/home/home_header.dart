import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/words.dart';
import '../../../server/dto/projects.dart';
import '../../../server/providers.dart';
import '../../../ui/text.dart';
import '../../project/project_root.dart';
import 'soft_line.dart';

/// The book's name, large, over how long it is.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final project = ref.watch(projectProvider(projectId)).value;
    if (project == null) return const SizedBox.shrink();
    final words = ref.watch(projectWordCountProvider(projectId)).value;
    // A dedication or a Part title is a page of the book, not a chapter of it.
    final chapters = chaptersInTree(project.chapters).where((c) => c.element == null).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        BrandTitle(project.project.displayTitle, size: BrandTitleSize.hero),
        SoftLine([plural(chapters, 'chapter'), if (words != null) '${formatWords(words)} words'].join(' · ')),
      ],
    );
  }
}

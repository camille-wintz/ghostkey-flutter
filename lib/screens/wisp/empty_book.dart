import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../access/capability.dart';
import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../server/providers.dart';
import '../../ui/button.dart';
import '../../ui/job_running.dart';
import '../../ui/text.dart';
import 'manuscript_import_run.dart';
import '../project/import_with_chat.dart';
import '../project/project_root.dart';
import 'critique/critique_card.dart';

/// A Wisp page over a book with nothing written in it (the desk's
/// `EmptyBook`): the manuscript is uploaded from here, and the page becomes
/// itself once the chapters are in.
class EmptyBook extends ConsumerWidget {
  const EmptyBook({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final run = ref.watch(manuscriptImportRunProvider(projectId));
    final importing = ref.read(manuscriptImportRunProvider(projectId).notifier);
    final rereading = importing.landed && ref.watch(projectProvider(projectId)).isLoading;
    final chat = ref.watch(capabilityProvider(roomFor(RoomKey.phantom).capability)).granted;
    final handoff = chat ? importing.handoff : null;

    return CritiqueCard(
      label: 'Empty book',
      children: [
        const BrandTitle('Bring your manuscript'),
        const SizedBox(height: 10),
        Text(
          'Wisp reads what you have written, and this book has no words yet.',
          style: DsStyle.prose(const DsStep(17, 24), color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
        ),
        if (run.running || rereading)
          JobRunning(
            progress: run.progress,
            starting: rereading ? 'Opening the chapters' : 'Sending the manuscript',
            note: 'The chapters land in this book.',
          )
        else ...[
          const SizedBox(height: 20),
          if (run.error case final error?) ...[
            UiText(error, step: DsText.ui, color: Ds.destructive),
            const SizedBox(height: 14),
          ],
          if (handoff != null) ...[
            GkButton(
              label: 'Import it with the chat',
              wide: true,
              onPressed: () => importWithChat(
                context,
                ref,
                projectId: projectId,
                file: (itemId: handoff.itemId, title: handoff.title),
                navigator: Navigator.of(context),
              ),
            ),
            const SizedBox(height: 8),
          ],
          GkButton(
            label: 'Upload manuscript',
            variant: handoff == null ? ButtonVariant.primary : ButtonVariant.outline,
            wide: true,
            lit: handoff == null,
            leading: const Icon(LucideIcons.fileUp, size: 16),
            onPressed: importing.bring,
          ),
          const SizedBox(height: 10),
          UiText('Word, EPUB, PDF or text.', step: DsText.ui, color: Ds.mid, align: TextAlign.center),
        ],
      ],
    );
  }
}

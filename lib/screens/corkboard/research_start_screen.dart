import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../corkboard/providers.dart';
import '../../ds/tokens.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/room_back_button.dart';
import '../../ui/text.dart';
import 'research_gathering.dart';
import 'research_run_screen.dart';

/// "What do you need to know?" — one question, the author's own links if they
/// have some, one button. While the
/// sources are gathered this page shows the gathering, and it keeps going if
/// the author leaves; when it lands, the sources take its place.
class ResearchStartScreen extends ConsumerStatefulWidget {
  const ResearchStartScreen({super.key, required this.projectId, this.question = ''});
  final String projectId;

  /// Asked already, on the page that led here.
  final String question;

  @override
  ConsumerState<ResearchStartScreen> createState() => _ResearchStartScreenState();
}

class _ResearchStartScreenState extends ConsumerState<ResearchStartScreen> {
  late final _question = TextEditingController(text: widget.question);
  final _links = TextEditingController();

  @override
  void dispose() {
    _question.dispose();
    _links.dispose();
    super.dispose();
  }

  Future<void> _research() async {
    final prompt = _question.text.trim();
    if (prompt.isEmpty) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(researchSourcesRunProvider(widget.projectId).notifier)
        .research(prompt, urls: _links.text.split(RegExp(r'\s+')).where((l) => l.isNotEmpty).toList());
  }

  void _landed(String? runId) {
    if (runId == null || !mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ResearchRunScreen(projectId: widget.projectId, runId: runId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final job = ref.watch(researchSourcesRunProvider(widget.projectId));
    ref.listen(researchSourcesRunProvider(widget.projectId), (was, now) {
      if (was?.running == true && !now.running && now.error == null) {
        _landed(ref.read(researchSourcesRunProvider(widget.projectId).notifier).landedOn);
      }
    });
    final credits = ref
        .watch(jobEstimateProvider((projectId: widget.projectId, kind: 'research_sources', params: 'prompt=estimate')))
        .value;

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(
                children: [
                  RoomBackButton(semanticLabel: 'Back to boards', onPressed: () => Navigator.of(context).pop()),
                  Eyebrow('Research', color: Ds.accent),
                ],
              ),
            ),
            Expanded(
              child: job.running
                  ? ResearchGathering(progress: job.progress)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 20, DsGeom.panelPad, 24),
                      children: [
                        const BrandTitle('What do you need to know?', size: BrandTitleSize.hero),
                        const SizedBox(height: 10),
                        Text(
                          'Ask a question; get the sources worth trusting.',
                          style: DsStyle.prose(
                            const DsStep(17, 24),
                            color: Ds.mid,
                          ).copyWith(fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 24),
                        const Eyebrow('Your question'),
                        const SizedBox(height: 8),
                        GkField(
                          controller: _question,
                          placeholder: "How was a 1920s speakeasy run, day to day? What did a lacemaker's workshop in Bruges look like?",
                          minLines: 5,
                          maxLines: 8,
                          maxLength: 2000,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Say what you want to know, in up to 2,000 characters.',
                          style: DsStyle.ui(DsText.ui, color: Ds.low),
                        ),
                        const SizedBox(height: 24),
                        const Eyebrow('Links of your own, if you have some'),
                        const SizedBox(height: 8),
                        GkField(
                          controller: _links,
                          placeholder: 'One web address a line',
                          keyboardType: TextInputType.multiline,
                          autocorrect: false,
                          minLines: 2,
                          maxLines: 5,
                        ),
                        if (job.error != null) ...[
                          const SizedBox(height: 16),
                          Text(job.error!, style: DsStyle.ui(DsText.body, color: Ds.attention300)),
                        ],
                      ],
                    ),
            ),
            if (!job.running)
              Padding(
                padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 8, DsGeom.panelPad, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GkButton(
                      label: 'Research it',
                      wide: true,
                      disabled: _question.text.trim().isEmpty,
                      onPressed: _research,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      credits == null ? 'About a minute.' : 'About $credits credits, and a minute or so.',
                      textAlign: TextAlign.center,
                      style: DsStyle.ui(DsText.ui, color: Ds.low),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

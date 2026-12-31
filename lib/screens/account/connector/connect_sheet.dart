import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../ds/tokens.dart';
import '../../../ui/notice_modal.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';
import 'address_card.dart';
import 'assistant_steps.dart';
import 'assistants.dart';

/// The address to paste, and how each assistant takes it from a phone.
Future<void> showConnectSheet(BuildContext context, {required String url}) => showGkSheet<void>(
  context,
  maxHeightFraction: 0.9,
  header: SheetHeader(eyebrow: 'Connect an app', onClose: () => Navigator.of(context).pop()),
  builder: (sheet) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Write with Claude or ChatGPT', style: DsStyle.prose(DsText.title, weight: FontWeight.w600)),
        const SizedBox(height: 10),
        UiText('You set it up once, in your browser rather than in their apps.', color: Ds.mid),
        const SizedBox(height: 20),
        AddressCard(url: url),
        for (final assistant in assistants) ...[
          const SizedBox(height: 12),
          AssistantSteps(assistant: assistant, onOpen: () => _open(sheet, assistant, url)),
        ],
      ],
    ),
  ),
);

Future<void> _open(BuildContext context, Assistant assistant, String url) async {
  if (assistant.copiesAddress) await Clipboard.setData(ClipboardData(text: url));
  final door = assistant.door(url);
  final ok = await launchUrl(door, mode: LaunchMode.externalApplication).catchError((_) => false);
  if (ok || !context.mounted) return;
  await showNoticeModal(
    context,
    eyebrow: assistant.name,
    title: 'Could not open the browser',
    action: 'OK',
    children: [NoticeText('Go to ${door.host}${door.path == '/' ? '' : door.path} and follow the steps from there.')],
  );
}

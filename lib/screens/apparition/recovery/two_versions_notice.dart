import 'package:flutter/material.dart';

import '../../../server/dto/projects.dart';
import '../../../ui/notice_modal.dart';
import '../../../ui/text_link.dart';

/// Says that a document was changed here and on another device, which of the
/// two the page shows ([phoneOnPage]), and where the other is. True when the
/// author wants to see it now.
Future<bool> showTwoVersionsNotice(
  BuildContext context, {
  required DocumentKind kind,
  required bool phoneOnPage,
}) async {
  var look = false;
  await showNoticeModal(
    context,
    eyebrow: 'Apparition',
    title: phoneOnPage ? 'This ${kind.name} was also changed on another device' : 'Words from this phone were waiting',
    action: 'Keep writing',
    children: [
      NoticeText(
        phoneOnPage
            ? "The page has this phone's words. What the other device wrote is in Earlier versions, whole."
            : 'They were never saved, and the ${kind.name} has changed since. The page shows the ${kind.name} as it is '
                  'now. Your words are in Earlier versions, on this phone only until you put them back.',
      ),
      Builder(
        builder: (context) => TextLink(
          'See Earlier versions',
          onPressed: () {
            look = true;
            Navigator.of(context).pop();
          },
        ),
      ),
    ],
  );
  return look;
}

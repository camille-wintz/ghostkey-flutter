import 'package:flutter/material.dart';

import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../server/dto/billing.dart';
import '../../server/secure_storage.dart';
import '../../ui/notice_modal.dart';
import '../../ui/text.dart';

const _title = 'Your account is suspended';

/// Why the account is suspended and what that leaves, as the desk says it
/// (`src/shared/access/SuspensionNotice.tsx`). The account screen shows it for
/// as long as it lasts; [tellSuspension] says it once over the shelf.
class SuspensionNotice extends StatelessWidget {
  const SuspensionNotice(this.suspension, {super.key});
  final Suspension suspension;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(_title, style: DsStyle.prose(DsText.title, weight: FontWeight.w600)),
      for (final line in _lines(suspension)) ...[const SizedBox(height: 14), line],
    ],
  );
}

Future<void> tellSuspension(BuildContext context, Suspension suspension) async {
  if (await getSuspensionSeen() == suspension.id || !context.mounted) return;
  await showNoticeModal(context, eyebrow: 'Your account', title: _title, action: 'OK', children: _lines(suspension));
  await setSuspensionSeen(suspension.id);
}

List<Widget> _lines(Suspension s) {
  final amount = formatPrice(s.refundMinor, s.refundCurrency);
  return [
    UiText(s.reason, color: Ds.hi),
    NoticeText(
      'Since ${formatBillingDate(s.at)}, this account is on the Free plan with the AI features turned off. '
      'Your books are all still here: you can open them, write in them and export them.',
    ),
    if (s.owed)
      NoticeText(
        amount != null
            ? "We ended your subscription and refunded $amount, the part of the month you hadn't used. "
                  'It can take up to ten days to reach you.'
            : "We're ending your subscription and refunding the part of the month you haven't used.",
      ),
    const NoticeText('If you think we got this wrong, write to support@ghost-key.app and a person will look again.'),
  ];
}

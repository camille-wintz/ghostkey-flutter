import 'package:flutter/widgets.dart';

import '../../server/dto/auth.dart';
import '../../server/errors.dart';
import '../../ui/confirm_sheet.dart';

/// Runs a sign-in, and when the account behind it is waiting to be deleted asks
/// whether to keep it. Yes runs [signIn] again with that answer; no leaves the
/// refusal standing, and the account goes on its day.
Future<AuthSession> signInOrKeep(BuildContext context, Future<AuthSession> Function(bool keep) signIn) async {
  try {
    return await signIn(false);
  } on ServerError catch (e) {
    if (e.code != 'account_deleting' || !context.mounted) rethrow;
    final keep = await showConfirmSheet(
      context,
      eyebrow: 'Your account',
      title: 'Keep your account?',
      message:
          'You asked us to delete this account, and it still has everything in it. Keep it and nothing is '
          "removed. A paid plan won't renew until you resume it from your account.",
      confirmLabel: 'Keep my account',
    );
    if (!keep) rethrow;
    return signIn(true);
  }
}

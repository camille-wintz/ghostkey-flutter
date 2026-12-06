import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/auth/api.dart';
import '../../server/dto/auth.dart';
import '../../server/errors.dart';
import '../../server/secure_storage.dart';
import '../../ui/button.dart';
import '../../ui/notice_modal.dart';
import '../../ui/text.dart';

/// Removes the password, then drops the copy this phone kept to rebuild a
/// session with: it no longer opens anything.
Future<void> _removeAndForget() async {
  await deletePassword();
  await clearStoredCredentials();
}

/// The account's password. A new one comes from the mailed link (the same one
/// sign-in asks for, opened on the web), and it can be removed only where
/// Google is also a way in. The three calls are parameters so a test can
/// stand in for the server.
Future<void> showPasswordDialog(
  BuildContext context, {
  required String email,
  Future<SignInMethods> Function() load = getSignInMethods,
  Future<void> Function(String email) sendLink = postForgotPassword,
  Future<void> Function() remove = _removeAndForget,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xC708060D),
    builder: (context) => Dialog(
      backgroundColor: const Color(0x00000000),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: _PasswordSteps(email: email, load: load, sendLink: sendLink, remove: remove),
    ),
  );
}

class _PasswordSteps extends StatefulWidget {
  const _PasswordSteps({
    required this.email,
    required this.load,
    required this.sendLink,
    required this.remove,
  });
  final String email;
  final Future<SignInMethods> Function() load;
  final Future<void> Function(String email) sendLink;
  final Future<void> Function() remove;

  @override
  State<_PasswordSteps> createState() => _PasswordStepsState();
}

class _PasswordStepsState extends State<_PasswordSteps> {
  SignInMethods? _methods;
  bool _loadFailed = false;
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final methods = await widget.load();
      if (mounted) setState(() => _methods = methods);
    } catch (e) {
      debugPrint('[account] sign-in methods failed: $e');
      if (mounted) {
        setState(() {
          _loadFailed = true;
          _error = messageFor(e);
        });
      }
    }
  }

  Future<void> _run(Future<void> Function() action, VoidCallback done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) setState(done);
    } catch (e) {
      debugPrint('[account] password action failed: $e');
      if (mounted) setState(() => _error = messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _send() => _run(() => widget.sendLink(widget.email), () => _sent = true);

  void _remove() => _run(
    widget.remove,
    () => _methods = SignInMethods(hasPassword: false, googleLinked: _methods?.googleLinked ?? true),
  );

  @override
  Widget build(BuildContext context) {
    final methods = _methods;
    final hasPassword = methods?.hasPassword ?? false;
    final removable = hasPassword && (methods?.googleLinked ?? false);
    final email = widget.email;
    final title = methods == null
        ? (_loadFailed ? 'Couldn\'t check your account' : 'Checking your account…')
        : hasPassword
        ? 'Reset your password'
        : 'You sign in with Google';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Ds.panel,
        border: Border.all(color: Ds.edge),
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Eyebrow('Password', color: Ds.accent),
          const SizedBox(height: 4),
          BrandTitle(title, size: BrandTitleSize.chrome),
          const SizedBox(height: 10),
          if (methods != null)
            NoticeText(
              _sent
                  ? 'A link is on its way to $email. It works once and expires in an hour.'
                  : hasPassword
                  ? 'We\'ll email $email a link to set a new one. Setting it signs you out on every '
                        'device, this one included.'
                  : 'There\'s no password on this account. If you\'d like one as well, we\'ll email '
                        '$email a link to set it. Setting it signs you out on every device, this one '
                        'included.',
            ),
          if (removable) ...[
            const SizedBox(height: 8),
            const NoticeText(
              'You also sign in with Google, so the password is optional. Remove it and Google is '
              'the only way in. You stay signed in, and a reset link sets a password again whenever '
              'you like.',
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            NoticeText(_error!),
          ],
          const SizedBox(height: 16),
          if (methods != null && !_sent) ...[
            GkButton(
              label: hasPassword ? 'Email me a reset link' : 'Email me a link',
              wide: true,
              disabled: _busy,
              onPressed: _send,
            ),
            const SizedBox(height: 10),
          ],
          if (removable) ...[
            GkButton(
              label: 'Remove password',
              variant: ButtonVariant.destructive,
              wide: true,
              disabled: _busy,
              onPressed: _remove,
            ),
            const SizedBox(height: 10),
          ],
          GkButton(
            label: 'Back',
            variant: ButtonVariant.outline,
            wide: true,
            disabled: _busy,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

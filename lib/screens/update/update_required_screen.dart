import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app_update/gate.dart';
import '../../app_update/play.dart';
import '../../ui/state_screen.dart';

/// The whole app while this build is older than the server serves. Opens
/// Play's update page once on arrival; the button opens it again for anyone
/// who stepped back out of it.
class UpdateRequiredScreen extends ConsumerStatefulWidget {
  const UpdateRequiredScreen({super.key});

  @override
  ConsumerState<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends ConsumerState<UpdateRequiredScreen> {
  bool _storeFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  Future<void> _update() async {
    final opened = await updateNow(ref.read(appUpdateProvider).packageName);
    if (mounted) setState(() => _storeFailed = !opened);
  }

  @override
  Widget build(BuildContext context) => StateScreen(
    message: 'This version of Ghostkey needs an update',
    detail: _storeFailed
        ? 'Google Play could not be opened. Update Ghostkey from the Play Store, then come back — your books are safe.'
        : 'Ghostkey has changed in a way this version can’t follow. Your books are safe; update to keep writing.',
    actionLabel: 'Update',
    onAction: _update,
    secondaryActionLabel: 'Check again',
    onSecondaryAction: () => ref.read(appUpdateProvider.notifier).check(),
  );
}

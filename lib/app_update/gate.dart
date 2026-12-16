import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../server/client_builds/api.dart';
import 'play.dart';
import 'rule.dart';

/// Whether this build may go on. The one owner of updating the app: asks the
/// server for this platform's minimum build and the store for a newer one, at
/// launch and when the app comes back after a while, and acts on the store's
/// answer itself. The root reads [AppUpdateState.required] and shows
/// nothing else while it is true.
class AppUpdateState {
  const AppUpdateState({this.required = false, this.packageName = ''});
  final bool required;
  final String packageName;
}

final appUpdateProvider = NotifierProvider<AppUpdateGate, AppUpdateState>(AppUpdateGate.new);

/// A phone left in a pocket for a day may have missed a minimum raised since.
const _askAgainAfter = Duration(minutes: 30);

class AppUpdateGate extends Notifier<AppUpdateState> {
  AppLifecycleListener? _lifecycle;
  DateTime? _hiddenAt;
  bool _offered = false;

  @override
  AppUpdateState build() {
    _lifecycle = AppLifecycleListener(onHide: () => _hiddenAt = DateTime.now(), onShow: _onShow);
    ref.onDispose(() => _lifecycle?.dispose());
    unawaited(check());
    return const AppUpdateState();
  }

  void _onShow() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt == null || DateTime.now().difference(hiddenAt) < _askAgainAfter) return;
    unawaited(check());
  }

  Future<void> check() async {
    final info = await PackageInfo.fromPlatform();
    final build = int.tryParse(info.buildNumber) ?? 0;
    final (minimum, store) = await (_minimumFor(defaultTargetPlatform.name), checkStore()).wait;
    final call = updateCall(
      build: build,
      minimum: minimum,
      storeHasUpdate: store?.available ?? false,
      downloaded: store?.downloaded ?? false,
      staleDays: store?.staleDays,
    );
    state = AppUpdateState(required: call == UpdateCall.required, packageName: info.packageName);
    switch (call) {
      case UpdateCall.install:
        await installDownloaded();
      case UpdateCall.offer when !_offered:
        // Once a run of the app: "not now" is an answer until the next launch.
        _offered = true;
        await offerUpdate();
      case UpdateCall.offer || UpdateCall.none || UpdateCall.required:
        break;
    }
  }

  /// Null when none is set or the server could not be reached: a server that
  /// is down must not read as "this build is too old".
  Future<int?> _minimumFor(String platform) async {
    try {
      return (await getClientBuilds()).minimum[platform];
    } catch (e) {
      debugPrint('[app_update] the minimum build could not be read: $e');
      return null;
    }
  }
}

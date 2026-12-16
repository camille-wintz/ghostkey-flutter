import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

// The one file that knows the app comes from Google Play. Another store, or
// iOS, is another file beside this one; nothing else imports in_app_update.

/// What the store says about this install, or null where there is no store to
/// ask: not Android, a debug build (its `.dev` id is not on Play), or an APK
/// installed by hand, which Play cannot update.
class StoreUpdate {
  const StoreUpdate({required this.available, required this.downloaded, required this.staleDays});
  final bool available;
  final bool downloaded;
  final int? staleDays;
}

bool get _playCanAsk => kReleaseMode && defaultTargetPlatform == TargetPlatform.android;

Future<StoreUpdate?> checkStore() async {
  if (!_playCanAsk) return null;
  try {
    final info = await InAppUpdate.checkForUpdate();
    return StoreUpdate(
      available: info.updateAvailability == UpdateAvailability.updateAvailable && info.flexibleUpdateAllowed,
      downloaded: info.installStatus == InstallStatus.downloaded,
      staleDays: info.clientVersionStalenessDays,
    );
  } catch (e) {
    // Not installed from Play, or Play is missing: there is no store to ask.
    debugPrint('[app_update] Play could not be asked: $e');
    return null;
  }
}

/// Play's own offer: the author says yes or not now, and the download runs in
/// the background. It installs on a later launch ([installDownloaded]).
Future<void> offerUpdate() async {
  try {
    await InAppUpdate.startFlexibleUpdate();
  } catch (e) {
    debugPrint('[app_update] the offer failed: $e');
  }
}

/// Install an update already downloaded. The app restarts into the new build.
Future<void> installDownloaded() async {
  try {
    await InAppUpdate.completeFlexibleUpdate();
  } catch (e) {
    debugPrint('[app_update] installing the download failed: $e');
  }
}

/// Update now, on Play's full-screen page. Where Play cannot do that (an APK
/// installed by hand, the new build not yet rolled out to this phone), open
/// the app's store page instead. False when neither could be opened.
Future<bool> updateNow(String packageName) async {
  if (_playCanAsk) {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability == UpdateAvailability.updateAvailable && info.immediateUpdateAllowed) {
        final result = await InAppUpdate.performImmediateUpdate();
        if (result == AppUpdateResult.success) return true;
        if (result == AppUpdateResult.userDeniedUpdate) return true;
      }
    } catch (e) {
      debugPrint('[app_update] the immediate update failed: $e');
    }
  }
  final page = Uri.parse('https://play.google.com/store/apps/details?id=$packageName');
  return launchUrl(page, mode: LaunchMode.externalApplication).catchError((_) => false);
}

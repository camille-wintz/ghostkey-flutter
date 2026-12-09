import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../client.dart';
import '../dto/fault.dart';
import '../errors.dart';

// What reaches Flutter's two last-resort handlers — a framework error (a
// build that threw, a layout overflow) and an error nothing caught on any
// zone — sent to the server's error log (`POST /api/errors`, read at the
// desk's /admin/errors). A `ServerError` is the server answering, and the
// server already recorded any 5xx, so neither is sent from here.
//
// Best-effort and bounded: a crash loop is still one fault, so past three
// reports of one shape, or 25 in all, the rest stay in the debug log.

const _sameFaultMax = 3;
const _faultsMax = 25;
final Map<String, int> _seen = {};
int _sent = 0;
String? _appVersion;

/// Installed once, from `main`, before `runApp`.
void installFaultReports() {
  PackageInfo.fromPlatform()
      .then<void>((info) => _appVersion = '${info.version}+${info.buildNumber}')
      .catchError((Object e) {
        debugPrint('[faults] could not read the app version: $e');
      });

  final previousFlutterHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    previousFlutterHandler?.call(details);
    if (details.silent) return;
    reportFault('flutter:${details.library ?? 'framework'}', details.exception, details.stack);
  };

  final previousPlatformHandler = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    reportFault('flutter:uncaught', error, stack);
    // Left to the previous handler (or unhandled) so the engine still prints it.
    return previousPlatformHandler?.call(error, stack) ?? false;
  };
}

/// Send one fault. Safe to call from anywhere; never throws.
void reportFault(String tag, Object error, StackTrace? stack) {
  if (error is ServerError) return;
  final message = error.toString();
  final key = '$tag\u0000${error.runtimeType}\u0000$message';
  final times = _seen[key] ?? 0;
  if (times >= _sameFaultMax || _sent >= _faultsMax) return;
  _seen[key] = times + 1;
  _sent++;

  final report = FaultReport(
    tag: tag,
    code: error.runtimeType.toString(),
    message: message.length > 1000 ? message.substring(0, 1000) : message,
    stack: stack?.toString(),
    appVersion: _appVersion,
  );
  apiFetch('/api/errors', method: 'POST', body: report.toJson()).then<void>((_) {}).catchError((Object e) {
    /* best-effort — the fault is already in the debug log */
    debugPrint('[faults] could not send a fault report: $e');
  });
}

/// A fault this app reports to `POST /api/errors` (`ClientErrorReport` in
/// ../ghostkey-server/openapi.yaml). `source` is always `flutter`.
class FaultReport {
  const FaultReport({required this.tag, this.code, this.message, this.stack, this.appVersion});

  final String tag;
  final String? code;
  final String? message;
  final String? stack;
  final String? appVersion;

  Map<String, Object?> toJson() => {
    'source': 'flutter',
    'tag': tag,
    'code': code,
    'message': message,
    'stack': stack,
    'app_version': appVersion,
  };
}

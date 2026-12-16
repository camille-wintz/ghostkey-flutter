import 'json.dart';

/// GET /api/client-builds: the oldest build each platform may still run.
/// Keys are platform names the server never enumerates; a missing one means
/// that platform has no minimum.
class ClientBuilds {
  const ClientBuilds(this.minimum);
  final Map<String, int> minimum;

  factory ClientBuilds.fromJson(Json json) {
    final raw = json['minimum'];
    return ClientBuilds({
      if (raw is Map)
        for (final MapEntry(:key, :value) in raw.entries)
          if (key is String && value is int) key: value,
    });
  }
}

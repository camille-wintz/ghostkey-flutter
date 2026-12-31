import 'json.dart';

/// `Connection` in openapi.yaml: an outside app (Claude, ChatGPT) holding a
/// live session on this account.
class Connection {
  const Connection({required this.clientId, required this.name, required this.connectedAt, required this.lastUsedAt});

  final String clientId;
  final String name;
  final String connectedAt;
  final String lastUsedAt;

  static Connection fromJson(Json json) => Connection(
    clientId: asString(json['client_id']),
    name: asString(json['name']),
    connectedAt: asString(json['connected_at']),
    lastUsedAt: asString(json['last_used_at']),
  );
}

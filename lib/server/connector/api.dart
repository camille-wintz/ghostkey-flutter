import '../client.dart';
import '../config.dart';
import '../dto/connector.dart';
import '../dto/json.dart';
import '../errors.dart';

/// The address an author pastes into Claude or ChatGPT.
String get connectorUrl => '$serverBaseUrl/api/mcp';

/// GET /api/me/connections — the apps connected to this account, most
/// recently used first.
Future<List<Connection>> listConnections() async {
  final res = await apiFetch('/api/me/connections');
  return asJsonList(res.jsonObject()['connections']).map(Connection.fromJson).toList();
}

/// DELETE /api/me/connections/{clientId} — every session the app holds ends.
/// One already gone (disconnected from the desk meanwhile) is what was asked.
Future<void> disconnectConnection(String clientId) async {
  try {
    await apiFetch('/api/me/connections/${Uri.encodeComponent(clientId)}', method: 'DELETE');
  } on ServerError catch (e) {
    if (e.status != 404) rethrow;
  }
}

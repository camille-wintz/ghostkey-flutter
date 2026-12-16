import '../client.dart';
import '../dto/client_builds.dart';

/// Asked with no session: a build too old for the server may be too old to
/// sign in.
Future<ClientBuilds> getClientBuilds() async {
  final res = await apiFetch('/api/client-builds', auth: false);
  return ClientBuilds.fromJson(res.jsonObject());
}

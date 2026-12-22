import 'dart:convert';
import 'dart:io';

import 'config.dart';
import 'tokens.dart';

// What every socket to the server needs before it can dial: the URL for a
// path, a token fresh enough to pass the handshake, and the subprotocol pair
// that carries it. Shared by the fanout socket (ws.dart) and a dictation
// session (lib/dictation/live.dart); neither knows the other exists.

String socketUrl(String path, [Map<String, String>? query]) =>
    Uri.parse('${serverBaseUrl.replaceFirst(RegExp('^http'), 'ws')}$path').replace(queryParameters: query).toString();

/// The access token for a handshake: the session's, unless [rejected] is that
/// very token or it is about to lapse — then a refreshed one (the same
/// serialized refresh every 401 goes through). Null when signed out, or when
/// the refresh failed.
Future<String?> handshakeToken({String? rejected}) async {
  final current = getAccessToken();
  final stale = current == null || current == rejected || _expiresSoon(current);
  return stale ? refreshAccessToken() : current;
}

Future<WebSocket> connectSocket(String url, String token, {required Duration timeout}) => WebSocket.connect(
  url,
  protocols: ['ghostkey-v1', 'bearer.$token'],
  customClient: HttpClient()..connectionTimeout = timeout,
);

/// Whether a failed [connectSocket] was the server refusing the token.
bool isTokenRefusal(Object e) => e is WebSocketException && e.httpStatusCode == 401;

/// A JWT whose `exp` is within half a minute. Unreadable reads as fresh: the
/// server's 401 is the authority, this only saves a refused dial.
bool _expiresSoon(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return false;
    final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
    if (payload is! Map || payload['exp'] is! num) return false;
    final exp = DateTime.fromMillisecondsSinceEpoch((payload['exp'] as num).toInt() * 1000);
    return exp.isBefore(DateTime.now().add(const Duration(seconds: 30)));
  } catch (_) {
    return false;
  }
}

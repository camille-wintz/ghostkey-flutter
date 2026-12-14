import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'dto/auth.dart';

// The two secrets this app keeps on the phone: the refresh token, and the
// credentials that let a session be rebuilt when the token chain is broken —
// plus who they belong to, so a launch with no connection can open on that
// account's offline copies, and which suspension notice was read. Nothing about project content is ever stored here.

const _refreshTokenKey = 'ghostkey_refresh_token';
const _credentialsKey = 'ghostkey_auth_credentials';
const _userKey = 'ghostkey_session_user';
const _suspensionSeenKey = 'ghostkey_suspension_seen';

const _storage = FlutterSecureStorage();

class StoredCredentials {
  const StoredCredentials({required this.email, required this.password});
  final String email;
  final String password;
}

Future<String?> getRefreshToken() => _storage.read(key: _refreshTokenKey);

Future<void> setRefreshToken(String token) => _storage.write(key: _refreshTokenKey, value: token);

Future<void> clearRefreshToken() => _storage.delete(key: _refreshTokenKey);

Future<AuthUser?> getSessionUser() async {
  try {
    final stored = await _storage.read(key: _userKey);
    return stored == null ? null : AuthUser.fromJson((jsonDecode(stored) as Map).cast<String, dynamic>());
  } catch (_) {
    return null;
  }
}

Future<void> setSessionUser(AuthUser user) => _storage.write(key: _userKey, value: jsonEncode(user.toJson()));

Future<void> clearSessionUser() => _storage.delete(key: _userKey);

/// The suspension this phone has already told its author about.
Future<String?> getSuspensionSeen() => _storage.read(key: _suspensionSeenKey);

Future<void> setSuspensionSeen(String id) => _storage.write(key: _suspensionSeenKey, value: id);

Future<StoredCredentials?> getStoredCredentials() async {
  final stored = await _storage.read(key: _credentialsKey);
  if (stored == null) return null;
  try {
    final data = jsonDecode(stored);
    if (data is Map<String, dynamic>) {
      final email = data['email'];
      final password = data['password'];
      if (email is String && password is String) {
        return StoredCredentials(email: email, password: password);
      }
    }
  } catch (_) {
    // Invalid cache entries are treated as absent credentials.
  }
  await clearStoredCredentials();
  return null;
}

Future<void> setStoredCredentials(StoredCredentials credentials) => _storage.write(
  key: _credentialsKey,
  value: jsonEncode({'email': credentials.email, 'password': credentials.password}),
);

Future<void> clearStoredCredentials() => _storage.delete(key: _credentialsKey);

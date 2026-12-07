import 'json.dart';

class AuthUser {
  const AuthUser({required this.id, required this.email, required this.emailVerified});

  final String id;
  final String email;

  /// Confirmed address? Reported, never enforced — the server signs unverified
  /// accounts in like any other; Account just badges them.
  final bool emailVerified;

  static AuthUser fromJson(Json json) =>
      AuthUser(id: asString(json['id']), email: asString(json['email']), emailVerified: asBool(json['email_verified']));

  Json toJson() => {'id': id, 'email': email, 'email_verified': emailVerified};
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.user,
    this.created = false,
  });

  final String accessToken;
  final String refreshToken;
  final String expiresAt;
  final AuthUser user;

  /// This call made the account. Google's door both signs in and registers,
  /// and only the server knows which it just did.
  final bool created;

  static AuthSession fromJson(Json json) => AuthSession(
    accessToken: asString(json['access_token']),
    refreshToken: asString(json['refresh_token']),
    expiresAt: asString(json['expires_at']),
    user: AuthUser.fromJson(asJson(json['user'])),
    created: json['created'] == true,
  );
}

/// The ways into an account: `GET /api/me/password`.
class SignInMethods {
  const SignInMethods({required this.hasPassword, required this.googleLinked});

  final bool hasPassword;
  final bool googleLinked;

  static SignInMethods fromJson(Json json) =>
      SignInMethods(hasPassword: asBool(json['has_password']), googleLinked: asBool(json['google_linked']));
}

/// `GET /api/me/preferences`, the one field this app reads. The other
/// fields (theme, locale, genres…) are the desk's for now; add them here
/// when the phone starts honouring them.
class Preferences {
  const Preferences({required this.featuredRoom});

  /// The room the project home leads with, a desk room key (`phantom`,
  /// `mara`…) or null when the account never chose. Checked by shape only on
  /// the server, so it can name a room this app does not carry.
  final String? featuredRoom;

  static Preferences fromJson(Json json) =>
      Preferences(featuredRoom: json['featured_room'] is String ? json['featured_room'] as String : null);
}

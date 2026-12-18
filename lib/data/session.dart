/// What a sign-in or a refresh hands back.
class Session {
  const Session({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String accessToken;

  /// Single use: every refresh returns a new one and revokes this.
  final String refreshToken;

  /// Access tokens last 30 minutes, as reported in `expires_in`.
  final DateTime expiresAt;
}

/// Holds the current session for the app's lifetime.
///
/// Deliberately in memory only. A shipping app would keep the refresh token in
/// the platform keystore (flutter_secure_storage) and restore it on launch;
/// this sample signs in on every cold start instead of shipping that plumbing.
class TokenStore {
  Session? _session;

  Session? get session => _session;

  bool get isSignedIn => _session != null;

  void save(Session session) => _session = session;

  void clear() => _session = null;
}

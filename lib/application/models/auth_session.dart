/// Authenticated client session persisted by [ISessionStore].
final class AuthSession {
  const AuthSession({
    required this.userId,
    required this.email,
    required this.accessToken,
    this.username,
  });

  final String userId;
  final String email;
  final String accessToken;

  /// Absent on sessions saved before FR-054.
  final String? username;
}

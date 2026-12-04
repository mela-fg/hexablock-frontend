/// Authenticated client session persisted by [ISessionStore].
final class AuthSession {
  const AuthSession({
    required this.userId,
    required this.email,
    required this.accessToken,
  });

  final String userId;
  final String email;
  final String accessToken;
}

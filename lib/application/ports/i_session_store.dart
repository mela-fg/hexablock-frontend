import '../models/auth_session.dart';

/// Output port for persisting and reading the active user's JWT session.
abstract interface class ISessionStore {
  Future<void> saveSession(AuthSession session);
  Future<AuthSession?> getSession();
  Future<void> clearSession();
}

import '../i_use_case.dart';
import '../models/auth_session.dart';
import '../ports/i_session_store.dart';

/// Reads the currently persisted [AuthSession] (`null` for guest mode, `UC-051`).
final class GetAuthSessionUseCase implements IUseCase<NoParams, AuthSession?> {
  GetAuthSessionUseCase({required ISessionStore sessionStore})
      : _sessionStore = sessionStore;

  final ISessionStore _sessionStore;

  @override
  Future<AuthSession?> execute(NoParams request) {
    return _sessionStore.getSession();
  }
}

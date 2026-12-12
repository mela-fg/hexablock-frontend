import '../i_use_case.dart';
import '../ports/i_session_store.dart';

/// Clears the active local [AuthSession], returning the client to guest mode (`UC-051`).
final class LogoutUseCase implements IUseCase<NoParams, void> {
  LogoutUseCase({required ISessionStore sessionStore})
      : _sessionStore = sessionStore;

  final ISessionStore _sessionStore;

  @override
  Future<void> execute(NoParams request) {
    return _sessionStore.clearSession();
  }
}

import '../i_use_case.dart';
import '../models/auth_credentials.dart';
import '../models/auth_session.dart';
import '../ports/i_auth_gateway.dart';
import '../ports/i_session_store.dart';

/// Authenticates an existing user and stores the resulting session locally.
final class LoginUseCase implements IUseCase<AuthCredentials, AuthSession> {
  LoginUseCase({
    required IAuthGateway authGateway,
    required ISessionStore sessionStore,
  })  : _authGateway = authGateway,
        _sessionStore = sessionStore;

  final IAuthGateway _authGateway;
  final ISessionStore _sessionStore;

  @override
  Future<AuthSession> execute(AuthCredentials request) async {
    request.validate();
    final session = await _authGateway.login(request);
    await _sessionStore.saveSession(session);
    return session;
  }
}

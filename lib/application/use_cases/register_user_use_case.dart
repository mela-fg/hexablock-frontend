import '../i_use_case.dart';
import '../models/auth_credentials.dart';
import '../models/auth_session.dart';
import '../ports/i_auth_gateway.dart';
import '../ports/i_session_store.dart';

/// Registers a new user account and stores the resulting authenticated session.
final class RegisterUserUseCase
    implements IUseCase<RegistrationCredentials, AuthSession> {
  RegisterUserUseCase({
    required IAuthGateway authGateway,
    required ISessionStore sessionStore,
  })  : _authGateway = authGateway,
        _sessionStore = sessionStore;

  final IAuthGateway _authGateway;
  final ISessionStore _sessionStore;

  @override
  Future<AuthSession> execute(RegistrationCredentials request) async {
    final normalized = request.normalizedForRegistration();
    final session = await _authGateway.register(normalized);
    await _sessionStore.saveSession(session);
    return session;
  }
}

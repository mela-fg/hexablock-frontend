import '../models/auth_credentials.dart';
import '../models/auth_session.dart';

/// Output port for user registration and login against the backend API.
abstract interface class IAuthGateway {
  Future<AuthSession> register(RegistrationCredentials credentials);
  Future<AuthSession> login(AuthCredentials credentials);
}

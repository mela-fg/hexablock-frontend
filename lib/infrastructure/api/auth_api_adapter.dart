import '../../application/models/auth_credentials.dart';
import '../../application/models/auth_session.dart';
import '../../application/ports/i_auth_gateway.dart';
import '../network/api_exception.dart';
import '../network/http_client_driver.dart';

/// HTTP adapter implementing [IAuthGateway] against `POST /auth/register` and
/// `POST /auth/login` on `hexablock-backend` (`FR-038`, `UC-051`).
final class AuthApiAdapter implements IAuthGateway {
  AuthApiAdapter({required HttpClientDriver httpClient})
      : _httpClient = httpClient;

  final HttpClientDriver _httpClient;

  @override
  Future<AuthSession> register(AuthCredentials credentials) async {
    final data = await _httpClient.postJson(
      '/auth/register',
      body: {
        'email': credentials.email,
        'password': credentials.password,
      },
    );
    return _parseSession(data);
  }

  @override
  Future<AuthSession> login(AuthCredentials credentials) async {
    final data = await _httpClient.postJson(
      '/auth/login',
      body: {
        'email': credentials.email,
        'password': credentials.password,
      },
    );
    return _parseSession(data);
  }

  AuthSession _parseSession(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Malformed authentication payload from server.');
    }
    final userId = data['userId'] as String?;
    final email = data['email'] as String?;
    final accessToken = data['accessToken'] as String?;
    if (userId == null || email == null || accessToken == null) {
      throw const ApiException('Incomplete authentication session from server.');
    }
    return AuthSession(
      userId: userId,
      email: email,
      accessToken: accessToken,
    );
  }
}

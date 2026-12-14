import '../../application/models/auth_credentials.dart';
import '../../application/models/auth_session.dart';
import '../../application/models/auth_failure.dart';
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
  Future<AuthSession> register(RegistrationCredentials credentials) async {
    final data = await _postAuth(
      '/auth/register',
      body: {
        'email': credentials.email,
        'password': credentials.password,
        'username': credentials.username,
      },
    );
    return _parseSession(data);
  }

  @override
  Future<AuthSession> login(AuthCredentials credentials) async {
    final data = await _postAuth(
      '/auth/login',
      body: {
        'email': credentials.email,
        'password': credentials.password,
      },
    );
    return _parseSession(data);
  }

  Future<dynamic> _postAuth(
    String path, {
    required Map<String, Object?> body,
  }) async {
    try {
      return await _httpClient.postJson(path, body: body);
    } on ApiException catch (error) {
      switch (error.statusCode) {
        case 400:
          throw AuthFailure.invalidRequest;
        case 409:
          throw switch (error.message) {
            'Username already registered' => AuthFailure.usernameTaken,
            'Email already registered' => AuthFailure.emailTaken,
            _ => AuthFailure.conflict,
          };
        default:
          rethrow;
      }
    }
  }

  AuthSession _parseSession(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Malformed authentication payload from server.');
    }
    final userId = data['userId'];
    final email = data['email'];
    final accessToken = data['accessToken'];
    final username = data['username'];
    if (userId is! String ||
        userId.isEmpty ||
        email is! String ||
        email.isEmpty ||
        username is! String ||
        username.isEmpty ||
        accessToken is! String ||
        accessToken.isEmpty) {
      throw const ApiException('Incomplete authentication session from server.');
    }
    return AuthSession(
      userId: userId,
      email: email,
      username: username,
      accessToken: accessToken,
    );
  }
}

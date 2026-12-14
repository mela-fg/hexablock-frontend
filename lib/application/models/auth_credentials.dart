import 'auth_failure.dart';

/// Email and password payload for login.
final class AuthCredentials {
  const AuthCredentials({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  /// Validates that both credential fields are non-blank before calling the API.
  void validate() {
    if (email.trim().isEmpty) {
      throw ArgumentError.value(email, 'email', 'Email cannot be empty.');
    }
    if (password.trim().isEmpty) {
      throw ArgumentError.value(
        password,
        'password',
        'Password cannot be empty.',
      );
    }
  }
}

/// Registration-only credentials for FR-054.
final class RegistrationCredentials extends AuthCredentials {
  const RegistrationCredentials({
    required super.email,
    required super.password,
    required this.username,
  });

  static const int minRegistrationPasswordLength = 8;
  static final RegExp _usernamePattern = RegExp(r'^[A-Za-z0-9_]{3,20}$');

  final String username;

  RegistrationCredentials normalizedForRegistration() {
    validate();
    if (password.length < minRegistrationPasswordLength) {
      throw ArgumentError.value(
        password,
        'password',
        'Password must contain at least $minRegistrationPasswordLength characters.',
      );
    }

    final trimmed = username.trim();
    if (!_usernamePattern.hasMatch(trimmed)) {
      throw AuthFailure.invalidUsername;
    }
    return RegistrationCredentials(
      email: email,
      password: password,
      username: trimmed.toLowerCase(),
    );
  }
}

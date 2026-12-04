/// Email and password payload for registration and login use cases.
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

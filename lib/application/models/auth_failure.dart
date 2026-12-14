/// Authentication failures that the presentation layer can localize.
enum AuthFailure implements Exception {
  invalidUsername,
  invalidRequest,
  usernameTaken,
  emailTaken,
  conflict,
}

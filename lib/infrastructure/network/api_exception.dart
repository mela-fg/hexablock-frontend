/// Exception thrown by [HttpClientDriver] when an API call fails due to
/// network issues, timeouts, malformed envelopes, or non-2xx HTTP responses.
final class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.cause,
  });

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() {
    final code = statusCode != null ? ' (HTTP $statusCode)' : '';
    return 'ApiException$code: $message';
  }
}

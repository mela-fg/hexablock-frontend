import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Shared Layer 4 HTTP driver communicating with `hexablock-backend` using
/// standardized `{ success, data, message }` JSON envelopes and Bearer JWTs.
final class HttpClientDriver {
  HttpClientDriver({
    required String baseUrl,
    http.Client? client,
    Duration timeout = const Duration(seconds: 10),
  })  : _baseUri = Uri.parse(_normalizeBaseUrl(baseUrl)),
        _client = client ?? http.Client(),
        _ownsClient = client == null,
        _timeout = timeout;

  final Uri _baseUri;
  final http.Client _client;
  final bool _ownsClient;
  final Duration _timeout;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(raw, 'baseUrl', 'Base URL cannot be empty.');
    }
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  /// Sends a `GET` request and returns the unwrapped `data` field from the envelope.
  Future<dynamic> getJson(
    String path, {
    Map<String, String>? queryParameters,
    String? bearerToken,
  }) {
    final uri = _buildUri(path, queryParameters: queryParameters);
    return _send(
      () => _client.get(uri, headers: _headers(bearerToken: bearerToken)),
    );
  }

  /// Sends a `POST` request with a JSON body and returns the unwrapped `data` field.
  Future<dynamic> postJson(
    String path, {
    required Map<String, Object?> body,
    String? bearerToken,
  }) {
    final uri = _buildUri(path);
    return _send(
      () => _client.post(
        uri,
        headers: _headers(bearerToken: bearerToken, hasBody: true),
        body: jsonEncode(body),
      ),
    );
  }

  /// Sends a `PUT` request with a JSON body and returns the unwrapped `data` field.
  Future<dynamic> putJson(
    String path, {
    required Map<String, Object?> body,
    String? bearerToken,
  }) {
    final uri = _buildUri(path);
    return _send(
      () => _client.put(
        uri,
        headers: _headers(bearerToken: bearerToken, hasBody: true),
        body: jsonEncode(body),
      ),
    );
  }

  /// Releases the underlying HTTP client if created internally by this driver.
  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  Uri _buildUri(String path, {Map<String, String>? queryParameters}) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final fullPath = '${_baseUri.path}$normalizedPath';
    return _baseUri.replace(
      path: fullPath,
      queryParameters:
          (queryParameters == null || queryParameters.isEmpty)
              ? null
              : queryParameters,
    );
  }

  Map<String, String> _headers({
    String? bearerToken,
    bool hasBody = false,
  }) {
    return {
      'Accept': 'application/json',
      if (hasBody) 'Content-Type': 'application/json',
      if (bearerToken != null && bearerToken.trim().isNotEmpty)
        'Authorization': 'Bearer ${bearerToken.trim()}',
    };
  }

  Future<dynamic> _send(Future<http.Response> Function() execute) async {
    final http.Response response;
    try {
      response = await execute().timeout(_timeout);
    } on TimeoutException catch (error) {
      throw ApiException('Request timed out.', cause: error);
    } catch (error) {
      throw ApiException('Network request failed.', cause: error);
    }

    final Map<String, dynamic> envelope;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Response body is not a JSON object.');
      }
      envelope = decoded;
    } catch (error) {
      throw ApiException(
        'Invalid JSON response from server.',
        statusCode: response.statusCode,
        cause: error,
      );
    }

    final success = envelope['success'] == true;
    final message = (envelope['message'] as String?) ??
        'Request failed with status ${response.statusCode}.';

    if (response.statusCode < 200 || response.statusCode >= 300 || !success) {
      throw ApiException(message, statusCode: response.statusCode);
    }

    return envelope['data'];
  }
}

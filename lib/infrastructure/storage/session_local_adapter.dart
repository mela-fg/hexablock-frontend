import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../application/models/auth_session.dart';
import '../../application/ports/i_session_store.dart';

/// Local persistence adapter storing the active [AuthSession] as JSON in
/// `SharedPreferences` (`ISessionStore`, `FR-038`, `NFR-007`).
final class SessionLocalAdapter implements ISessionStore {
  SessionLocalAdapter({
    Future<SharedPreferences>? preferences,
  }) : _preferencesFuture = preferences ?? SharedPreferences.getInstance();

  static const String storageKey = 'hexablock_auth_session';
  final Future<SharedPreferences> _preferencesFuture;

  @override
  Future<void> saveSession(AuthSession session) async {
    final prefs = await _preferencesFuture;
    final payload = jsonEncode({
      'userId': session.userId,
      'email': session.email,
      'accessToken': session.accessToken,
    });
    await prefs.setString(storageKey, payload);
  }

  @override
  Future<AuthSession?> getSession() async {
    final prefs = await _preferencesFuture;
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final userId = decoded['userId'] as String?;
      final email = decoded['email'] as String?;
      final accessToken = decoded['accessToken'] as String?;
      if (userId == null ||
          userId.trim().isEmpty ||
          email == null ||
          email.trim().isEmpty ||
          accessToken == null ||
          accessToken.trim().isEmpty) {
        return null;
      }
      return AuthSession(
        userId: userId,
        email: email,
        accessToken: accessToken,
      );
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> clearSession() async {
    final prefs = await _preferencesFuture;
    await prefs.remove(storageKey);
  }
}

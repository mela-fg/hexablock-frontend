import 'dart:convert';

import 'package:hexablock_frontend/application/models/auth_credentials.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/score_submission.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_level_catalog.dart';

/// Object Mother encapsulating deterministic fixtures and backend JSON envelopes
/// for isolated HTTP and local-storage adapter unit tests.
abstract final class InfrastructureMother {
  static const String baseUrl = 'https://api.hexablock.test';

  static AuthCredentials credentials({
    String email = 'player@hexablock.test',
    String password = 'neon-password-123',
  }) =>
      AuthCredentials(email: email, password: password);

  static RegistrationCredentials registrationCredentials() =>
      const RegistrationCredentials(
        email: 'player@hexablock.test',
        password: 'neon-password-123',
        username: 'player_01',
      );

  static String legacySessionJson() => jsonEncode(
        authSessionPayload()..remove('username'),
      );

  static AuthSession session({
    String userId = 'user-42',
    String email = 'player@hexablock.test',
    String accessToken = 'jwt-token-abc',
    String? username = 'player_01',
  }) =>
      AuthSession(
        userId: userId,
        email: email,
        accessToken: accessToken,
        username: username,
      );

  static PlayerProgress progress({
    String gameId = 'hexa-fit',
    int bestScore = 1500,
    Set<String> completedLevels = const {'fit-01', 'fit-02'},
    Map<String, int> starsByLevel = const {'fit-01': 3, 'fit-02': 2},
  }) =>
      PlayerProgress(
        gameId: gameId,
        bestScore: bestScore,
        completedLevels: completedLevels,
        starsByLevel: starsByLevel,
      );

  static ScoreSubmission scoreSubmission({
    String gameId = 'hexa-lines',
    int score = 2400,
    String? levelId,
  }) =>
      ScoreSubmission(
        gameId: gameId,
        score: score,
        levelId: levelId,
      );

  static String envelopeJson({
    required bool success,
    required Object? data,
    required String message,
  }) =>
      jsonEncode({
        'success': success,
        'data': data,
        'message': message,
      });

  static Map<String, Object?> authSessionPayload({
    String userId = 'user-42',
    String email = 'player@hexablock.test',
    String accessToken = 'jwt-token-abc',
  }) =>
      {
        'userId': userId,
        'email': email,
        'accessToken': accessToken,
        'username': 'player_01',
      };

  static Map<String, Object?> progressPayload({
    String userId = 'user-42',
    String gameId = 'hexa-fit',
    int bestScore = 1500,
    List<String> completedLevels = const ['fit-01', 'fit-02'],
    Map<String, int> starsByLevel = const {'fit-01': 3, 'fit-02': 2},
    String updatedAt = '2026-12-13T18:00:00.000Z',
  }) =>
      {
        'userId': userId,
        'gameId': gameId,
        'bestScore': bestScore,
        'completedLevels': completedLevels,
        'starsByLevel': starsByLevel,
        'updatedAt': updatedAt,
      };

  static List<Map<String, Object?>> leaderboardPayload({
    String gameId = 'hexa-fit',
    String? levelId = 'fit-01',
  }) =>
      [
        {
          'id': 'score-1',
          'userId': 'user-top',
          'username': 'neon_top',
          'gameId': gameId,
          'levelId': levelId,
          'score': 3200,
          'achievedAt': '2026-12-13T17:00:00.000Z',
        },
        {
          'id': 'score-2',
          'userId': 'user-second',
          'username': 'neon_ace',
          'gameId': gameId,
          'levelId': levelId,
          'score': 2800,
          'achievedAt': '2026-12-13T17:05:00.000Z',
        },
      ];

  static Map<String, Object?> fitLevelRecordPayload({
    String levelId = 'fit-01',
    int version = 1,
    int parSecondsOverride = 30,
  }) {
    final base = FitLevelCatalog.allLevels().first;
    final definition = Map<String, Object>.from(FitLevelCatalog.toJson(base));
    final goals = Map<String, Object>.from(
      definition['goals']! as Map<String, Object>,
    );
    goals['parSeconds'] = parSecondsOverride;
    definition['goals'] = goals;
    return {
      'gameId': 'hexa-fit',
      'levelId': levelId,
      'version': version,
      'definition': definition,
    };
  }
}

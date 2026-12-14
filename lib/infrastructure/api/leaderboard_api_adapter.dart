import '../../application/models/leaderboard_entry.dart';
import '../../application/models/score_submission.dart';
import '../../application/ports/i_leaderboard_gateway.dart';
import '../network/api_exception.dart';
import '../network/http_client_driver.dart';

/// HTTP adapter implementing [ILeaderboardGateway] against `GET /leaderboard`
/// and `POST /leaderboard` on `hexablock-backend` (`FR-044`, `FR-048`, `UC-053`).
final class LeaderboardApiAdapter implements ILeaderboardGateway {
  LeaderboardApiAdapter({required HttpClientDriver httpClient})
      : _httpClient = httpClient;

  final HttpClientDriver _httpClient;

  @override
  Future<List<LeaderboardEntry>> getTop({
    required String gameId,
    String? levelId,
  }) async {
    final query = <String, String>{
      'gameId': gameId,
      if (levelId != null && levelId.trim().isNotEmpty)
        'levelId': levelId.trim(),
    };
    final data = await _httpClient.getJson(
      '/leaderboard',
      queryParameters: query,
    );
    if (data is! List<dynamic>) {
      throw const ApiException('Malformed leaderboard payload from server.');
    }

    final entries = <LeaderboardEntry>[];
    for (var i = 0; i < data.length; i++) {
      final raw = data[i];
      if (raw is! Map<String, dynamic>) {
        throw const ApiException('Malformed leaderboard entry from server.');
      }
      final userId = raw['userId'] as String?;
      final entryGameId = (raw['gameId'] as String?) ?? gameId;
      final score = (raw['score'] as num?)?.toInt();
      final username = raw['username'];
      if (userId == null || score == null || username is! String || username.trim().isEmpty) {
        throw const ApiException('Incomplete leaderboard entry from server.');
      }
      entries.add(
        LeaderboardEntry(
          rank: i + 1,
          userId: userId,
          username: username,
          gameId: entryGameId,
          score: score,
          levelId: raw['levelId'] as String?,
        ),
      );
    }
    return List<LeaderboardEntry>.unmodifiable(entries);
  }

  @override
  Future<void> submitScore(
    ScoreSubmission submission,
    String accessToken,
  ) async {
    final body = <String, Object?>{
      'gameId': submission.gameId,
      'score': submission.score,
      if (submission.levelId != null && submission.levelId!.trim().isNotEmpty)
        'levelId': submission.levelId!.trim(),
    };
    await _httpClient.postJson(
      '/leaderboard',
      bearerToken: accessToken,
      body: body,
    );
  }
}

import '../../application/models/sync_result.dart';
import '../../application/ports/i_progress_sync_gateway.dart';
import '../../domain/engine/player_progress.dart';
import '../network/api_exception.dart';
import '../network/http_client_driver.dart';

/// HTTP adapter implementing [IProgressSyncGateway] against `GET /progress`
/// and `PUT /progress` on `hexablock-backend` (`FR-044`, `UC-053`).
final class ProgressSyncApiAdapter implements IProgressSyncGateway {
  ProgressSyncApiAdapter({required HttpClientDriver httpClient})
      : _httpClient = httpClient;

  final HttpClientDriver _httpClient;

  @override
  Future<SyncResult> upsert(PlayerProgress progress, String accessToken) async {
    try {
      final data = await _httpClient.putJson(
        '/progress',
        bearerToken: accessToken,
        body: {
          'gameId': progress.gameId,
          'bestScore': progress.bestScore,
          'completedLevels': progress.completedLevels.toList(),
          'starsByLevel': progress.starsByLevel,
        },
      );
      final updatedAtRaw =
          data is Map<String, dynamic> ? data['updatedAt'] as String? : null;
      final syncedAt = updatedAtRaw != null
          ? (DateTime.tryParse(updatedAtRaw)?.toUtc() ?? DateTime.now().toUtc())
          : DateTime.now().toUtc();
      return SyncResult(synced: true, syncedAt: syncedAt);
    } on ApiException catch (error) {
      return SyncResult(
        synced: false,
        syncedAt: DateTime.now().toUtc(),
        errorMessage: error.message,
      );
    }
  }

  @override
  Future<PlayerProgress?> fetch(String gameId, String accessToken) async {
    final data = await _httpClient.getJson(
      '/progress',
      queryParameters: {'gameId': gameId},
      bearerToken: accessToken,
    );
    if (data == null) {
      return null;
    }
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Malformed progress payload from server.');
    }

    final completedLevels =
        (data['completedLevels'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toSet();
    final starsRaw = data['starsByLevel'] as Map<String, dynamic>? ?? const {};
    final starsByLevel = <String, int>{
      for (final entry in starsRaw.entries)
        entry.key: (entry.value as num).toInt(),
    };

    return PlayerProgress(
      gameId: (data['gameId'] as String?) ?? gameId,
      bestScore: (data['bestScore'] as num?)?.toInt() ?? 0,
      completedLevels: completedLevels,
      starsByLevel: starsByLevel,
    );
  }
}

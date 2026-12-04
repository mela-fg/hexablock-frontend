import '../../domain/engine/player_progress.dart';
import '../models/sync_result.dart';

/// Output port for syncing per-variant [PlayerProgress] with the backend API.
abstract interface class IProgressSyncGateway {
  Future<SyncResult> upsert(PlayerProgress progress, String accessToken);
  Future<PlayerProgress?> fetch(String gameId, String accessToken);
}

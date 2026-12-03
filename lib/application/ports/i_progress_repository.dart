import '../../domain/engine/player_progress.dart';

/// Output port for local player progress persistence scoped by `gameId`.
abstract interface class IProgressRepository {
  Future<void> save(PlayerProgress progress);
  Future<PlayerProgress?> findByGame(String gameId);
}

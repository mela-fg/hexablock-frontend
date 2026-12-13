import '../../domain/engine/player_progress.dart';
import '../i_use_case.dart';
import '../ports/i_progress_repository.dart';

/// Loads locally persisted [PlayerProgress] for a given `gameId` (`UC-052`).
final class GetProgressUseCase implements IUseCase<String, PlayerProgress?> {
  GetProgressUseCase({required IProgressRepository repository})
      : _repository = repository;

  final IProgressRepository _repository;

  @override
  Future<PlayerProgress?> execute(String gameId) {
    if (gameId.trim().isEmpty) {
      throw ArgumentError.value(gameId, 'gameId', 'Game ID cannot be empty.');
    }
    return _repository.findByGame(gameId);
  }
}

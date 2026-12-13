import '../../domain/engine/player_progress.dart';
import '../i_use_case.dart';
import '../ports/i_progress_repository.dart';

/// Persists player progress locally for any variant.
final class SaveProgressUseCase implements IUseCase<PlayerProgress, void> {
  SaveProgressUseCase({required IProgressRepository repository})
      : _repository = repository;

  final IProgressRepository _repository;

  @override
  Future<void> execute(PlayerProgress request) async {
    if (request.gameId.trim().isEmpty) {
      throw ArgumentError.value(
        request.gameId,
        'gameId',
        'Game ID cannot be empty.',
      );
    }
    final existing = await _repository.findByGame(request.gameId);
    final merged = existing != null ? existing.merge(request) : request;
    return _repository.save(merged);
  }
}

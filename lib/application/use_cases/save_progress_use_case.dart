import '../../domain/engine/player_progress.dart';
import '../i_use_case.dart';
import '../ports/i_progress_repository.dart';

/// Persists player progress locally for any variant.
final class SaveProgressUseCase implements IUseCase<PlayerProgress, void> {
  SaveProgressUseCase({required IProgressRepository repository})
      : _repository = repository;

  final IProgressRepository _repository;

  @override
  Future<void> execute(PlayerProgress request) {
    return _repository.save(request);
  }
}

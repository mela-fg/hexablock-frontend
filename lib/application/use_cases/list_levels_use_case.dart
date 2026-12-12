import '../../domain/levels/level_definition.dart';
import '../i_use_case.dart';
import '../ports/i_level_repository.dart';

/// Lists all typed [LevelDefinition] entries available for a variant (`UC-050`).
final class ListLevelsUseCase<TPiece>
    implements IUseCase<String, List<LevelDefinition<TPiece>>> {
  ListLevelsUseCase({required ILevelRepository<TPiece> levels})
      : _levels = levels;

  final ILevelRepository<TPiece> _levels;

  @override
  Future<List<LevelDefinition<TPiece>>> execute(String gameId) {
    if (gameId.trim().isEmpty) {
      throw ArgumentError.value(gameId, 'gameId', 'Game ID cannot be empty.');
    }
    return _levels.listByGame(gameId);
  }
}

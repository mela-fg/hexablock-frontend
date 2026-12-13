import '../../domain/levels/level_definition.dart';
import '../i_use_case.dart';
import '../ports/i_level_repository.dart';

/// Query parameters for fetching a typed level definition.
final class LevelQuery {
  const LevelQuery({
    required this.gameId,
    required this.levelId,
  });

  final String gameId;
  final String levelId;
}

/// Loads a generic [LevelDefinition] from local assets or remote API.
final class GetLevelUseCase<TPiece>
    implements IUseCase<LevelQuery, LevelDefinition<TPiece>> {
  GetLevelUseCase({required ILevelRepository<TPiece> levels})
      : _levels = levels;

  final ILevelRepository<TPiece> _levels;

  @override
  Future<LevelDefinition<TPiece>> execute(LevelQuery request) {
    if (request.gameId.trim().isEmpty) {
      throw ArgumentError.value(
        request.gameId,
        'gameId',
        'Game ID cannot be empty.',
      );
    }
    if (request.levelId.trim().isEmpty) {
      throw ArgumentError.value(
        request.levelId,
        'levelId',
        'Level ID cannot be empty.',
      );
    }
    return _levels.get(request.gameId, request.levelId);
  }
}

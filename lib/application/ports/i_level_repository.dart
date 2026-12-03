import '../../domain/levels/level_definition.dart';

/// Output port for loading level definitions from local assets or backend API.
abstract interface class ILevelRepository<TPiece> {
  Future<LevelDefinition<TPiece>> get(String gameId, String levelId);
  Future<List<LevelDefinition<TPiece>>> listByGame(String gameId);
}

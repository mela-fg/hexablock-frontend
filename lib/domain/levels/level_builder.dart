import '../contracts/i_level_builder.dart';
import '../geometry/board_shape.dart';
import 'level_definition.dart';

/// Concrete Builder (GoF) for constructing immutable [LevelDefinition] blueprints.
final class LevelBuilder<TPiece> implements ILevelBuilder<TPiece> {
  String? _gameId;
  String? _levelId;
  BoardShape? _shape;
  List<TPiece> _pieces = const [];
  Map<String, Object> _goals = const {};

  @override
  void setGameId(String gameId) {
    final normalized = gameId.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(gameId, 'gameId', 'Game ID cannot be empty.');
    }
    _gameId = normalized;
  }

  @override
  void setLevelId(String levelId) {
    final normalized = levelId.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        levelId,
        'levelId',
        'Level ID cannot be empty.',
      );
    }
    _levelId = normalized;
  }

  @override
  void setShape(BoardShape shape) {
    _shape = shape;
  }

  @override
  void setPieces(List<TPiece> pieces) {
    _pieces = List<TPiece>.of(pieces);
  }

  @override
  void setGoals(Map<String, Object> goals) {
    _goals = Map<String, Object>.of(goals);
  }

  @override
  LevelDefinition<TPiece> build() {
    final gameId = _gameId;
    final levelId = _levelId;
    final shape = _shape;
    if (gameId == null || levelId == null || shape == null) {
      throw StateError(
        'LevelBuilder requires gameId, levelId, and shape before build().',
      );
    }
    return LevelDefinition<TPiece>(
      gameId: gameId,
      levelId: levelId,
      shape: shape,
      pieces: _pieces,
      goals: _goals,
    );
  }
}

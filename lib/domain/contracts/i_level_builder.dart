import '../geometry/board_shape.dart';
import '../levels/level_definition.dart';

/// Builder contract for assembling validated [LevelDefinition] instances.
abstract interface class ILevelBuilder<TPiece> {
  void setGameId(String gameId);
  void setLevelId(String levelId);
  void setShape(BoardShape shape);
  void setPieces(List<TPiece> pieces);
  void setGoals(Map<String, Object> goals);
  LevelDefinition<TPiece> build();
}

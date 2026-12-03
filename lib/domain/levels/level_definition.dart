import '../geometry/board_shape.dart';

/// Generic level definition shared across level-based variants (e.g. Hexa Fit, Hexa Sort).
final class LevelDefinition<TPiece> {
  LevelDefinition({
    required this.gameId,
    required this.levelId,
    required this.shape,
    List<TPiece> pieces = const [],
    Map<String, Object> goals = const {},
  })  : pieces = List<TPiece>.unmodifiable(pieces),
        goals = Map<String, Object>.unmodifiable(goals);

  final String gameId;
  final String levelId;
  final BoardShape shape;
  final List<TPiece> pieces;
  final Map<String, Object> goals;
}

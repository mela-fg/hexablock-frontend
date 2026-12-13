import '../../geometry/hex_coord.dart';
import 'color_stack.dart';

/// Immutable variant state for a Hexa Sort match (`FR-024`–`FR-029`).
final class SortState {
  SortState({
    required this.levelId,
    required this.goalsReached,
    required this.targetGoals,
    required Iterable<ColorStack> tray,
    this.score = 0,
    this.moveCount = 0,
    this.parMoves = 12,
    this.starsEarned = 0,
    this.lastClearedTiles = 0,
    this.lastClearedStacks = 0,
    this.lastCascadeSteps = 0,
    this.lastPlacedCoord,
  }) : tray = List<ColorStack>.unmodifiable(tray);

  final String levelId;
  final int goalsReached;
  final int targetGoals;
  final List<ColorStack> tray;
  final int score;
  final int moveCount;
  final int parMoves;
  final int starsEarned;
  final int lastClearedTiles;
  final int lastClearedStacks;
  final int lastCascadeSteps;
  final HexCoord? lastPlacedCoord;

  SortState copyWith({
    String? levelId,
    int? goalsReached,
    int? targetGoals,
    Iterable<ColorStack>? tray,
    int? score,
    int? moveCount,
    int? parMoves,
    int? starsEarned,
    int? lastClearedTiles,
    int? lastClearedStacks,
    int? lastCascadeSteps,
    HexCoord? lastPlacedCoord,
    bool clearLastPlacedCoord = false,
  }) {
    return SortState(
      levelId: levelId ?? this.levelId,
      goalsReached: goalsReached ?? this.goalsReached,
      targetGoals: targetGoals ?? this.targetGoals,
      tray: tray ?? this.tray,
      score: score ?? this.score,
      moveCount: moveCount ?? this.moveCount,
      parMoves: parMoves ?? this.parMoves,
      starsEarned: starsEarned ?? this.starsEarned,
      lastClearedTiles: lastClearedTiles ?? this.lastClearedTiles,
      lastClearedStacks: lastClearedStacks ?? this.lastClearedStacks,
      lastCascadeSteps: lastCascadeSteps ?? this.lastCascadeSteps,
      lastPlacedCoord: clearLastPlacedCoord
          ? null
          : (lastPlacedCoord ?? this.lastPlacedCoord),
    );
  }
}

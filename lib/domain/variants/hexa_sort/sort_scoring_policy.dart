import '../../contracts/i_scoring_policy.dart';
import '../../engine/rule_resolution.dart';
import 'sort_state.dart';

/// Pure scoring & star policy for Hexa Sort (`FR-009`, `FR-027`, `FR-028`, `FR-040`).
final class SortScoringPolicy implements IScoringPolicy<SortState> {
  const SortScoringPolicy();

  @override
  SortState applyScore(
    SortState state,
    RuleResolution<SortState> resolution,
  ) {
    const placementBonus = 5;
    final cascadeBonus = state.lastCascadeSteps * 10;
    final clearPoints = state.lastClearedTiles * 15;
    final multiClearBonus = state.lastClearedStacks > 1
        ? (state.lastClearedStacks - 1) * 50
        : 0;
    final nextScore =
        state.score + placementBonus + cascadeBonus + clearPoints + multiClearBonus;

    final won = state.goalsReached >= state.targetGoals;
    final stars = won ? _computeStars(state.moveCount, state.parMoves) : 0;

    return state.copyWith(
      score: nextScore,
      starsEarned: stars,
    );
  }

  int _computeStars(int moveCount, int parMoves) {
    final effectivePar = parMoves < 1 ? 1 : parMoves;
    if (moveCount <= effectivePar) {
      return 3;
    }
    if (moveCount <= (effectivePar * 1.5).ceil()) {
      return 2;
    }
    return 1;
  }
}

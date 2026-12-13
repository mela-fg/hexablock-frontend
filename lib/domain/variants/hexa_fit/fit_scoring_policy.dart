import 'dart:math' as math;

import '../../contracts/i_scoring_policy.dart';
import '../../engine/rule_resolution.dart';
import 'fit_state.dart';

/// Assigns 1–3 stars and score on Hexa Fit completion based on moves & time (`FR-023`).
final class FitScoringPolicy implements IScoringPolicy<FitState> {
  const FitScoringPolicy();

  @override
  FitState applyScore(FitState state, RuleResolution<FitState> resolution) {
    if (resolution.clearedCount <= 0) {
      return state.copyWith(starsEarned: 0, score: 0);
    }

    final totalPieces =
        state.placedPieces.length + state.remainingPieces.length;
    final parMoves = state.parMoves > 0 ? state.parMoves : totalPieces;
    final parSeconds = state.parSeconds > 0 ? state.parSeconds : 60;

    final stars = calculateStars(
      moveCount: state.moveCount,
      elapsedSeconds: state.elapsedSeconds,
      parMoves: parMoves,
      parSeconds: parSeconds,
    );
    final moveBonus = math.max(0, (parMoves * 2 - state.moveCount) * 50);
    final timeBonus = math.max(0, (parSeconds * 2 - state.elapsedSeconds) * 5);
    final score = stars * 500 + moveBonus + timeBonus;

    return state.copyWith(
      starsEarned: stars,
      score: score,
    );
  }

  /// Pure deterministic star rating calculation (`FR-023`).
  static int calculateStars({
    required int moveCount,
    required int elapsedSeconds,
    required int parMoves,
    required int parSeconds,
  }) {
    if (moveCount <= parMoves && elapsedSeconds <= parSeconds) {
      return 3;
    }
    if (moveCount <= parMoves + 3 && elapsedSeconds <= parSeconds * 2) {
      return 2;
    }
    return 1;
  }
}

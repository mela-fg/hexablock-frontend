import '../../contracts/i_scoring_policy.dart';
import '../../engine/rule_resolution.dart';
import 'lines_state.dart';

/// Scores placed cells plus quadratic combo and streak bonuses in Hexa Lines.
final class LinesScoringPolicy implements IScoringPolicy<LinesState> {
  const LinesScoringPolicy();

  @override
  LinesState applyScore(
    LinesState state,
    RuleResolution<LinesState> resolution,
  ) {
    final placedPoints = state.lastPlacedCells * 10;
    final clearedLines = resolution.clearedCount;
    final linePoints =
        clearedLines > 0 ? clearedLines * 100 * clearedLines : 0;
    final streakBonus =
        clearedLines > 0 && state.streak > 1 ? (state.streak - 1) * 50 : 0;

    return state.copyWith(
      score: state.score + placedPoints + linePoints + streakBonus,
    );
  }
}

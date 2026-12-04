import '../../contracts/i_scoring_policy.dart';
import '../../engine/rule_resolution.dart';
import 'merge_state.dart';

/// Adds the sum of merged tile values produced on the current slide.
final class MergeScoringPolicy implements IScoringPolicy<MergeState> {
  const MergeScoringPolicy();

  @override
  MergeState applyScore(
    MergeState state,
    RuleResolution<MergeState> resolution,
  ) {
    return state.copyWith(score: state.score + state.lastMergePoints);
  }
}

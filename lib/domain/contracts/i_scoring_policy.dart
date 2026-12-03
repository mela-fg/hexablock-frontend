import '../engine/rule_resolution.dart';

/// Strategy contract for computing score/star updates after rule resolution.
abstract interface class IScoringPolicy<TState extends Object> {
  TState applyScore(TState state, RuleResolution<TState> resolution);
}

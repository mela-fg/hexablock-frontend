/// Immutable state for Hexa Merge (score, target tile value, seed, and last merges).
final class MergeState {
  MergeState({
    required this.score,
    required this.targetValue,
    required this.seed,
    this.lastMergePoints = 0,
    List<int> lastMergedValues = const [],
  }) : lastMergedValues = List<int>.unmodifiable(lastMergedValues);

  final int score;
  final int targetValue;
  final int seed;
  final int lastMergePoints;
  final List<int> lastMergedValues;

  MergeState copyWith({
    int? score,
    int? targetValue,
    int? seed,
    int? lastMergePoints,
    List<int>? lastMergedValues,
  }) {
    return MergeState(
      score: score ?? this.score,
      targetValue: targetValue ?? this.targetValue,
      seed: seed ?? this.seed,
      lastMergePoints: lastMergePoints ?? this.lastMergePoints,
      lastMergedValues: lastMergedValues ?? this.lastMergedValues,
    );
  }
}

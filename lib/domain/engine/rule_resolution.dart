/// Result of resolving the effects of a move.
final class RuleResolution<TState extends Object> {
  const RuleResolution({
    required this.nextState,
    this.clearedCount = 0,
  });

  final TState nextState;
  final int clearedCount;
}
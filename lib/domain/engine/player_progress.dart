/// Variant-agnostic player progress summary shared by local storage and API sync.
final class PlayerProgress {
  PlayerProgress({
    required this.gameId,
    required this.bestScore,
    Set<String> completedLevels = const {},
    Map<String, int> starsByLevel = const {},
  })  : completedLevels = Set<String>.unmodifiable(completedLevels),
        starsByLevel = Map<String, int>.unmodifiable(starsByLevel);

  final String gameId;
  final int bestScore;
  final Set<String> completedLevels;
  final Map<String, int> starsByLevel;
}

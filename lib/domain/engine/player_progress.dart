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

  /// Monotonically merges [incoming] progress for the same [gameId], preserving
  /// the highest score, union of completed levels, and highest stars per level.
  PlayerProgress merge(PlayerProgress incoming) {
    if (gameId != incoming.gameId) {
      throw ArgumentError(
        'Cannot merge progress from different games ($gameId vs ${incoming.gameId}).',
      );
    }
    final mergedStars = Map<String, int>.of(starsByLevel);
    for (final entry in incoming.starsByLevel.entries) {
      final current = mergedStars[entry.key] ?? 0;
      mergedStars[entry.key] = entry.value > current ? entry.value : current;
    }
    return PlayerProgress(
      gameId: gameId,
      bestScore: incoming.bestScore > bestScore ? incoming.bestScore : bestScore,
      completedLevels: {...completedLevels, ...incoming.completedLevels},
      starsByLevel: mergedStars,
    );
  }
}

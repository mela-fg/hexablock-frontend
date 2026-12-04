/// Score payload submitted to the global leaderboard scoped by `gameId`.
final class ScoreSubmission {
  const ScoreSubmission({
    required this.gameId,
    required this.score,
    this.levelId,
  });

  final String gameId;
  final int score;
  final String? levelId;
}

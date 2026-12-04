/// Single ranked entry returned by the backend leaderboard endpoint.
final class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.gameId,
    required this.score,
    this.levelId,
  });

  final int rank;
  final String userId;
  final String displayName;
  final String gameId;
  final int score;
  final String? levelId;
}

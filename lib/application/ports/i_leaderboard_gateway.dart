import '../models/leaderboard_entry.dart';
import '../models/score_submission.dart';

/// Output port for querying and submitting variant leaderboard scores.
abstract interface class ILeaderboardGateway {
  Future<List<LeaderboardEntry>> getTop({
    required String gameId,
    String? levelId,
  });

  Future<void> submitScore(ScoreSubmission submission, String accessToken);
}

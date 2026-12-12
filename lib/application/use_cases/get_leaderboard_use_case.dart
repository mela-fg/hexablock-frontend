import '../i_use_case.dart';
import '../models/leaderboard_entry.dart';
import '../ports/i_leaderboard_gateway.dart';

/// Query parameters for fetching rankings scoped by `gameId` and optional `levelId`.
final class LeaderboardQuery {
  const LeaderboardQuery({
    required this.gameId,
    this.levelId,
  });

  final String gameId;
  final String? levelId;
}

/// Fetches top leaderboard entries from the backend API.
final class GetLeaderboardUseCase
    implements IUseCase<LeaderboardQuery, List<LeaderboardEntry>> {
  GetLeaderboardUseCase({required ILeaderboardGateway gateway})
      : _gateway = gateway;

  final ILeaderboardGateway _gateway;

  @override
  Future<List<LeaderboardEntry>> execute(LeaderboardQuery request) {
    if (request.gameId.trim().isEmpty) {
      throw ArgumentError.value(
        request.gameId,
        'gameId',
        'Game ID cannot be empty.',
      );
    }
    return _gateway.getTop(
      gameId: request.gameId,
      levelId: request.levelId,
    );
  }
}

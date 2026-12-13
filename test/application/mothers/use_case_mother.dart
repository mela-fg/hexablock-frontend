import 'package:hexablock_frontend/application/models/auth_credentials.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/score_submission.dart';
import 'package:hexablock_frontend/application/use_cases/get_leaderboard_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';

/// Object Mother encapsulating deterministic fixtures for Layer 2 use-case tests.
abstract final class UseCaseMother {
  static AuthSession activeSession({
    String userId = 'user-1',
    String email = 'player@hexablock.app',
    String accessToken = 'jwt-token-123',
  }) =>
      AuthSession(userId: userId, email: email, accessToken: accessToken);

  static AuthCredentials shortPasswordCredentials() => const AuthCredentials(
        email: 'player@hexablock.app',
        password: 'short',
      );

  static PlayerProgress progress({
    String gameId = 'hexa-fit',
    int bestScore = 500,
    Set<String> completedLevels = const {'fit-01'},
    Map<String, int> starsByLevel = const {'fit-01': 2},
  }) =>
      PlayerProgress(
        gameId: gameId,
        bestScore: bestScore,
        completedLevels: completedLevels,
        starsByLevel: starsByLevel,
      );

  static LevelDefinition<String> level({
    String gameId = 'hexa-fit',
    String levelId = 'fit-01',
  }) =>
      LevelDefinition<String>(
        gameId: gameId,
        levelId: levelId,
        shape: BoardShape.hexagon(1),
        pieces: const ['p1'],
        goals: const {'targetMoves': 5},
      );

  static StartGameRequest seededMergeRequest(int seed) => StartGameRequest(
        gameId: 'hexa-merge',
        seed: seed,
      );

  static ScoreSubmission negativeScoreSubmission() => const ScoreSubmission(
        gameId: 'hexa-lines',
        score: -5,
      );

  static LeaderboardQuery blankGameLeaderboardQuery() =>
      const LeaderboardQuery(gameId: '   ');
}

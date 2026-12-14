import 'package:hexablock_frontend/application/models/auth_credentials.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/score_submission.dart';
import 'package:hexablock_frontend/application/use_cases/get_leaderboard_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_level_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';

/// Object Mother encapsulating deterministic fixtures for Layer 2 use-case tests.
abstract final class UseCaseMother {
  static AuthSession activeSession({
    String userId = 'user-1',
    String email = 'player@hexablock.app',
    String accessToken = 'jwt-token-123',
  }) =>
      AuthSession(userId: userId, email: email, accessToken: accessToken);

  static AuthCredentials validCredentials({
    String email = 'dev@hexablock.app',
    String password = 'secret123',
  }) =>
      AuthCredentials(email: email, password: password);

  static AuthCredentials blankEmailCredentials() => const AuthCredentials(
        email: ' ',
        password: 'secret123',
      );

  static AuthCredentials blankPasswordCredentials() => const AuthCredentials(
        email: 'dev@hexablock.app',
        password: '',
      );

  static RegistrationCredentials registrationCredentials({String username = ' Player_01 '}) =>
      RegistrationCredentials(email: 'dev@hexablock.app', password: 'secret123', username: username);

  static RegistrationCredentials shortPasswordCredentials() => const RegistrationCredentials(
        username: 'player_01',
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
    int radius = 1,
    List<String> pieces = const ['p1'],
    Map<String, Object> goals = const {'targetMoves': 5},
  }) =>
      LevelDefinition<String>(
        gameId: gameId,
        levelId: levelId,
        shape: BoardShape.hexagon(radius),
        pieces: pieces,
        goals: goals,
      );

  static LevelQuery levelQuery({
    String gameId = 'hexa-fit',
    String levelId = 'fit-01',
  }) =>
      LevelQuery(gameId: gameId, levelId: levelId);

  static StartGameRequest fakeGameRequest({int? seed}) => StartGameRequest(
        gameId: 'fake',
        seed: seed,
      );

  static StartGameRequest seededMergeRequest(int seed) => StartGameRequest(
        gameId: 'hexa-merge',
        seed: seed,
      );

  static HexCoord originMove() => const HexCoord(0, 0);

  static ScoreSubmission scoreSubmission({
    String gameId = 'hexa-merge',
    int score = 2048,
    String? levelId,
  }) =>
      ScoreSubmission(gameId: gameId, score: score, levelId: levelId);

  static ScoreSubmission negativeScoreSubmission() => const ScoreSubmission(
        gameId: 'hexa-lines',
        score: -5,
      );

  static LeaderboardQuery leaderboardQuery({
    String gameId = 'hexa-fit',
    String? levelId = 'fit-03',
  }) =>
      LeaderboardQuery(gameId: gameId, levelId: levelId);

  static LeaderboardQuery blankGameLeaderboardQuery() =>
      const LeaderboardQuery(gameId: '   ');

  static String enabledVariantId() => 'hexa-sort';

  static String disabledVariantId() => 'hexa-fill';

  static String unknownVariantId() => 'hexa-unknown';

  static String blankVariantId() => '   ';
}

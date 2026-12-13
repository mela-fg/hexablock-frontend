import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/models/auth_credentials.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/leaderboard_entry.dart';
import 'package:hexablock_frontend/application/models/score_submission.dart';
import 'package:hexablock_frontend/application/models/sync_result.dart';
import 'package:hexablock_frontend/application/ports/i_auth_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_leaderboard_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_level_repository.dart';
import 'package:hexablock_frontend/application/ports/i_progress_sync_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_session_store.dart';
import 'package:hexablock_frontend/application/use_cases/get_leaderboard_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_level_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/login_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/register_user_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/submit_score_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/sync_progress_use_case.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';

final class _InMemorySessionStore implements ISessionStore {
  AuthSession? _current;

  @override
  Future<void> clearSession() async {
    _current = null;
  }

  @override
  Future<AuthSession?> getSession() async => _current;

  @override
  Future<void> saveSession(AuthSession session) async {
    _current = session;
  }
}

final class _FakeAuthGateway implements IAuthGateway {
  @override
  Future<AuthSession> register(AuthCredentials credentials) async {
    return AuthSession(
      userId: 'user-reg',
      email: credentials.email,
      accessToken: 'jwt-register',
    );
  }

  @override
  Future<AuthSession> login(AuthCredentials credentials) async {
    return AuthSession(
      userId: 'user-login',
      email: credentials.email,
      accessToken: 'jwt-login',
    );
  }
}

final class _FakeSyncGateway implements IProgressSyncGateway {
  String? lastToken;
  PlayerProgress? lastProgress;

  @override
  Future<PlayerProgress?> fetch(String gameId, String accessToken) async =>
      lastProgress;

  @override
  Future<SyncResult> upsert(PlayerProgress progress, String accessToken) async {
    lastProgress = progress;
    lastToken = accessToken;
    return SyncResult(
      synced: true,
      syncedAt: DateTime.utc(2026, 12, 4, 10, 45),
    );
  }
}

final class _FakeLeaderboardGateway implements ILeaderboardGateway {
  String? lastQueryGameId;
  String? lastQueryLevelId;
  ScoreSubmission? lastSubmission;
  String? lastToken;

  @override
  Future<List<LeaderboardEntry>> getTop({
    required String gameId,
    String? levelId,
  }) async {
    lastQueryGameId = gameId;
    lastQueryLevelId = levelId;
    return [
      LeaderboardEntry(
        rank: 1,
        userId: 'u1',
        displayName: 'Player1',
        gameId: gameId,
        score: 1500,
        levelId: levelId,
      ),
    ];
  }

  @override
  Future<void> submitScore(
    ScoreSubmission submission,
    String accessToken,
  ) async {
    lastSubmission = submission;
    lastToken = accessToken;
  }
}

final class _FakeLevelRepository implements ILevelRepository<String> {
  @override
  Future<LevelDefinition<String>> get(String gameId, String levelId) async {
    return LevelDefinition<String>(
      gameId: gameId,
      levelId: levelId,
      shape: BoardShape.hexagon(2),
      pieces: const ['piece_a', 'piece_b'],
      goals: const {'targetMoves': 10},
    );
  }

  @override
  Future<List<LevelDefinition<String>>> listByGame(String gameId) async {
    return [await get(gameId, 'level_1')];
  }
}

void main() {
  group('Remote, Auth, Leaderboard & Level Use Cases', () {
    test('should_register_and_persist_session_when_credentials_are_valid', () async {
      // Arrange
      final store = _InMemorySessionStore();
      final useCase = RegisterUserUseCase(
        authGateway: _FakeAuthGateway(),
        sessionStore: store,
      );

      // Act
      final session = await useCase.execute(
        const AuthCredentials(
          email: 'dev@hexablock.app',
          password: 'secret123',
        ),
      );

      // Assert
      expect(session.userId, 'user-reg');
      expect((await store.getSession())?.accessToken, 'jwt-register');
    });

    test('should_login_and_persist_session_when_credentials_are_valid', () async {
      // Arrange
      final store = _InMemorySessionStore();
      final useCase = LoginUseCase(
        authGateway: _FakeAuthGateway(),
        sessionStore: store,
      );

      // Act
      final session = await useCase.execute(
        const AuthCredentials(
          email: 'dev@hexablock.app',
          password: 'secret123',
        ),
      );

      // Assert
      expect(session.userId, 'user-login');
      expect((await store.getSession())?.accessToken, 'jwt-login');
    });

    test('should_throw_argument_error_when_auth_credentials_are_blank', () async {
      // Arrange
      final store = _InMemorySessionStore();
      final login = LoginUseCase(
        authGateway: _FakeAuthGateway(),
        sessionStore: store,
      );

      // Act & Assert
      await expectLater(
        () => login.execute(const AuthCredentials(email: ' ', password: '123')),
        throwsArgumentError,
      );
      await expectLater(
        () => login.execute(const AuthCredentials(email: 'a@b.c', password: '')),
        throwsArgumentError,
      );
    });

    test('should_sync_progress_with_token_when_session_is_active', () async {
      // Arrange
      final store = _InMemorySessionStore();
      await store.saveSession(
        const AuthSession(
          userId: 'u1',
          email: 'dev@hexablock.app',
          accessToken: 'jwt-sync',
        ),
      );
      final gateway = _FakeSyncGateway();
      final useCase = SyncProgressUseCase(gateway: gateway, sessionStore: store);
      final progress = PlayerProgress(gameId: 'hexa-lines', bestScore: 910);

      // Act
      final result = await useCase.execute(progress);

      // Assert
      expect(result.synced, isTrue);
      expect(gateway.lastToken, 'jwt-sync');
      expect(gateway.lastProgress?.bestScore, 910);
    });

    test('should_skip_sync_gracefully_when_syncing_progress_without_session', () async {
      // Arrange
      final useCase = SyncProgressUseCase(
        gateway: _FakeSyncGateway(),
        sessionStore: _InMemorySessionStore(),
      );

      // Act
      final result = await useCase.execute(
        PlayerProgress(gameId: 'hexa-lines', bestScore: 10),
      );

      // Assert
      expect(result.synced, isFalse);
      expect(result.errorMessage, isNotNull);
    });

    test('should_fetch_leaderboard_filtered_by_game_and_level_when_querying', () async {
      // Arrange
      final gateway = _FakeLeaderboardGateway();
      final useCase = GetLeaderboardUseCase(gateway: gateway);

      // Act
      final entries = await useCase.execute(
        const LeaderboardQuery(gameId: 'hexa-fit', levelId: 'fit-03'),
      );

      // Assert
      expect(gateway.lastQueryGameId, 'hexa-fit');
      expect(gateway.lastQueryLevelId, 'fit-03');
      expect(entries, hasLength(1));
      expect(entries.first.score, 1500);
    });

    test('should_submit_score_with_token_when_session_is_active', () async {
      // Arrange
      final store = _InMemorySessionStore();
      await store.saveSession(
        const AuthSession(
          userId: 'u1',
          email: 'dev@hexablock.app',
          accessToken: 'jwt-score',
        ),
      );
      final gateway = _FakeLeaderboardGateway();
      final useCase = SubmitScoreUseCase(gateway: gateway, sessionStore: store);

      // Act
      await useCase.execute(
        const ScoreSubmission(gameId: 'hexa-merge', score: 2048),
      );

      // Assert
      expect(gateway.lastToken, 'jwt-score');
      expect(gateway.lastSubmission?.gameId, 'hexa-merge');
      expect(gateway.lastSubmission?.score, 2048);
    });

    test('should_fetch_typed_level_definition_when_calling_get_level_use_case', () async {
      // Arrange
      final useCase = GetLevelUseCase<String>(levels: _FakeLevelRepository());

      // Act
      final level = await useCase.execute(
        const LevelQuery(gameId: 'hexa-fit', levelId: 'fit-01'),
      );

      // Assert
      expect(level.gameId, 'hexa-fit');
      expect(level.levelId, 'fit-01');
      expect(level.pieces, const ['piece_a', 'piece_b']);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/i_use_case.dart';
import 'package:hexablock_frontend/application/models/auth_credentials.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/leaderboard_entry.dart';
import 'package:hexablock_frontend/application/models/score_submission.dart';
import 'package:hexablock_frontend/application/models/sync_result.dart';
import 'package:hexablock_frontend/application/ports/i_auth_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_leaderboard_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_level_repository.dart';
import 'package:hexablock_frontend/application/ports/i_progress_repository.dart';
import 'package:hexablock_frontend/application/ports/i_progress_sync_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_session_store.dart';
import 'package:hexablock_frontend/application/use_cases/fetch_remote_progress_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_auth_session_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_leaderboard_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_progress_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/list_levels_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/logout_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/pause_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/register_user_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/resume_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/save_progress_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/submit_score_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/sync_progress_use_case.dart';
import 'package:hexablock_frontend/domain/engine/game_session.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/slide_move.dart';

import '../mothers/use_case_mother.dart';

final class _MemoryProgressRepository implements IProgressRepository {
  final Map<String, PlayerProgress> _store = {};

  @override
  Future<PlayerProgress?> findByGame(String gameId) async => _store[gameId];

  @override
  Future<void> save(PlayerProgress progress) async {
    _store[progress.gameId] = progress;
  }
}

final class _MemorySessionStore implements ISessionStore {
  AuthSession? _session;

  @override
  Future<void> clearSession() async => _session = null;

  @override
  Future<AuthSession?> getSession() async => _session;

  @override
  Future<void> saveSession(AuthSession session) async => _session = session;
}

final class _StubSyncGateway implements IProgressSyncGateway {
  PlayerProgress? remoteProgress;
  int fetchCalls = 0;

  @override
  Future<PlayerProgress?> fetch(String gameId, String accessToken) async {
    fetchCalls++;
    return remoteProgress;
  }

  @override
  Future<SyncResult> upsert(PlayerProgress progress, String accessToken) async {
    remoteProgress = progress;
    return SyncResult(synced: true, syncedAt: DateTime.utc(2026, 12, 12));
  }
}

final class _StubLevelRepository implements ILevelRepository<String> {
  final List<LevelDefinition<String>> items;
  _StubLevelRepository(this.items);

  @override
  Future<LevelDefinition<String>> get(String gameId, String levelId) async =>
      items.firstWhere((e) => e.gameId == gameId && e.levelId == levelId);

  @override
  Future<List<LevelDefinition<String>>> listByGame(String gameId) async =>
      items.where((e) => e.gameId == gameId).toList();
}

final class _StubAuthGateway implements IAuthGateway {
  @override
  Future<AuthSession> login(AuthCredentials credentials) async =>
      UseCaseMother.activeSession(email: credentials.email);

  @override
  Future<AuthSession> register(AuthCredentials credentials) async =>
      UseCaseMother.activeSession(email: credentials.email);
}

final class _StubLeaderboardGateway implements ILeaderboardGateway {
  @override
  Future<List<LeaderboardEntry>> getTop({
    required String gameId,
    String? levelId,
  }) async =>
      const [];

  @override
  Future<void> submitScore(
    ScoreSubmission submission,
    String accessToken,
  ) async {}
}

/// Test API for `SaveProgressUseCase` & `GetProgressUseCase` (`UC-052`).
final class ProgressUseCasesApiTest {
  final _MemoryProgressRepository _repo = _MemoryProgressRepository();
  PlayerProgress? _loaded;

  Future<void> given_existing_local_progress(PlayerProgress progress) async {
    await _repo.save(progress);
  }

  Future<void> when_saving_progress(PlayerProgress incoming) async {
    final useCase = SaveProgressUseCase(repository: _repo);
    await useCase.execute(incoming);
  }

  Future<void> when_loading_progress(String gameId) async {
    final useCase = GetProgressUseCase(repository: _repo);
    _loaded = await useCase.execute(gameId);
  }

  void then_progress_merges_monotonically({
    required int expectedBestScore,
    required Set<String> expectedCompletedLevels,
    required Map<String, int> expectedStars,
  }) {
    expect(_loaded, isNotNull);
    expect(_loaded!.bestScore, expectedBestScore);
    expect(_loaded!.completedLevels, expectedCompletedLevels);
    expect(_loaded!.starsByLevel, expectedStars);
  }
}

/// Test API for `FetchRemoteProgressUseCase` & `SyncProgressUseCase` (`UC-053`).
final class RemoteProgressUseCasesApiTest {
  final _MemorySessionStore _store = _MemorySessionStore();
  final _StubSyncGateway _gateway = _StubSyncGateway();
  PlayerProgress? _fetched;
  SyncResult? _syncResult;

  Future<void> given_active_session_with_remote_progress(
    PlayerProgress remote,
  ) async {
    await _store.saveSession(UseCaseMother.activeSession());
    _gateway.remoteProgress = remote;
  }

  void given_guest_session() {}

  Future<void> when_fetching_remote_progress(String gameId) async {
    final useCase = FetchRemoteProgressUseCase(
      gateway: _gateway,
      sessionStore: _store,
    );
    _fetched = await useCase.execute(gameId);
  }

  Future<void> when_syncing_progress(PlayerProgress progress) async {
    final useCase = SyncProgressUseCase(
      gateway: _gateway,
      sessionStore: _store,
    );
    _syncResult = await useCase.execute(progress);
  }

  void then_remote_progress_is_returned(int expectedBestScore) {
    expect(_fetched, isNotNull);
    expect(_fetched!.bestScore, expectedBestScore);
    expect(_gateway.fetchCalls, 1);
  }

  void then_guest_fetch_returns_null_without_calling_gateway() {
    expect(_fetched, isNull);
    expect(_gateway.fetchCalls, 0);
  }

  void then_guest_sync_skips_gracefully() {
    expect(_syncResult, isNotNull);
    expect(_syncResult!.synced, isFalse);
    expect(_syncResult!.errorMessage, isNotNull);
  }
}

/// Test API for `GetAuthSessionUseCase`, `LogoutUseCase` & `RegisterUserUseCase` (`UC-051`).
final class AuthSessionUseCasesApiTest {
  final _MemorySessionStore _store = _MemorySessionStore();
  AuthSession? _session;
  Object? _error;

  Future<void> given_saved_session() async {
    await _store.saveSession(UseCaseMother.activeSession());
  }

  Future<void> when_getting_session() async {
    final useCase = GetAuthSessionUseCase(sessionStore: _store);
    _session = await useCase.execute(const NoParams());
  }

  Future<void> when_logging_out() async {
    final useCase = LogoutUseCase(sessionStore: _store);
    await useCase.execute(const NoParams());
  }

  Future<void> when_registering_with(AuthCredentials credentials) async {
    final useCase = RegisterUserUseCase(
      authGateway: _StubAuthGateway(),
      sessionStore: _store,
    );
    try {
      _session = await useCase.execute(credentials);
    } catch (e) {
      _error = e;
    }
  }

  void then_session_is_present() => expect(_session, isNotNull);

  void then_session_is_null() => expect(_session, isNull);

  void then_argument_error_is_thrown() => expect(_error, isA<ArgumentError>());
}

/// Test API for `ListLevelsUseCase` (`UC-050`).
final class ListLevelsUseCaseApiTest {
  late _StubLevelRepository _repo;
  List<LevelDefinition<String>> _result = const [];

  void given_levels(List<LevelDefinition<String>> levels) {
    _repo = _StubLevelRepository(levels);
  }

  Future<void> when_listing_levels(String gameId) async {
    final useCase = ListLevelsUseCase<String>(levels: _repo);
    _result = await useCase.execute(gameId);
  }

  void then_levels_count_is(int expected) => expect(_result, hasLength(expected));
}

/// Test API for `PauseGameUseCase` & `ResumeGameUseCase` (`UC-005`).
final class PauseResumeUseCasesApiTest {
  late StartedGame<MergeTile, SlideMove, MergeState> _started;
  GameSession<MergeState>? _session;

  Future<void> given_started_merge_game() async {
    final start = StartGameUseCase<MergeTile, SlideMove, MergeState, MergeTile>(
      factory: const MergeFactory(),
    );
    _started = await start.execute(UseCaseMother.seededMergeRequest(99));
  }

  Future<void> when_pausing_game() async {
    final pause = PauseGameUseCase<MergeTile, SlideMove, MergeState>(
      engine: _started.engine,
    );
    _session = await pause.execute(const NoParams());
  }

  Future<void> when_resuming_game() async {
    final resume = ResumeGameUseCase<MergeTile, SlideMove, MergeState>(
      engine: _started.engine,
    );
    _session = await resume.execute(const NoParams());
  }

  void then_status_is(GameStatus expected) {
    expect(_session?.status, expected);
  }
}

/// Test API for seeded `StartGameUseCase` with `MergeFactory` (`UC-002`).
final class SeededStartGameApiTest {
  late StartedGame<MergeTile, SlideMove, MergeState> _first;
  late StartedGame<MergeTile, SlideMove, MergeState> _second;

  void given_merge_factory_with_default_seed() {}

  Future<void> when_starting_two_games_with_request_seed(int seed) async {
    final start = StartGameUseCase<MergeTile, SlideMove, MergeState, MergeTile>(
      factory: const MergeFactory(),
    );
    _first = await start.execute(UseCaseMother.seededMergeRequest(seed));
    _second = await start.execute(UseCaseMother.seededMergeRequest(seed));
  }

  void then_initial_boards_are_identical() {
    for (final coord in _first.engine.board.shape.coordinates) {
      expect(
        _first.engine.board.getContent(coord),
        _second.engine.board.getContent(coord),
      );
    }
  }
}

/// Test API for leaderboard & score input guards (`UC-053`).
final class LeaderboardGuardsApiTest {
  final _MemorySessionStore _store = _MemorySessionStore();
  Object? _error;

  Future<void> given_authenticated_session() async {
    await _store.saveSession(UseCaseMother.activeSession());
  }

  Future<void> when_submitting_score(ScoreSubmission submission) async {
    final useCase = SubmitScoreUseCase(
      gateway: _StubLeaderboardGateway(),
      sessionStore: _store,
    );
    try {
      await useCase.execute(submission);
    } catch (e) {
      _error = e;
    }
  }

  Future<void> when_querying_leaderboard(LeaderboardQuery query) async {
    final useCase = GetLeaderboardUseCase(gateway: _StubLeaderboardGateway());
    try {
      await useCase.execute(query);
    } catch (e) {
      _error = e;
    }
  }

  void then_argument_error_is_thrown() => expect(_error, isA<ArgumentError>());
}

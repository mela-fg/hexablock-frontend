// ignore_for_file: non_constant_identifier_names

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/i_use_case.dart';
import 'package:hexablock_frontend/application/models/auth_credentials.dart';
import 'package:hexablock_frontend/application/models/auth_failure.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/game_variant_descriptor.dart';
import 'package:hexablock_frontend/application/models/leaderboard_entry.dart';
import 'package:hexablock_frontend/application/models/score_submission.dart';
import 'package:hexablock_frontend/application/models/sync_result.dart';
import 'package:hexablock_frontend/application/use_cases/apply_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/fetch_remote_progress_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_auth_session_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_leaderboard_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_level_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/get_progress_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/hydrate_progress_on_auth_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/list_levels_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/login_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/logout_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/pause_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/redo_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/register_user_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/resume_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/save_progress_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/select_variant_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/submit_score_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/sync_progress_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/undo_move_use_case.dart';
import 'package:hexablock_frontend/domain/engine/game_session.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/move_result.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/slide_move.dart';
import 'package:hexablock_frontend/infrastructure/aop/tracing_use_case_decorator.dart';

import '../doubles/in_memory_application_doubles.dart';
import '../mothers/use_case_mother.dart';

/// Test API for `SaveProgressUseCase` & `GetProgressUseCase` (`UC-052`).
final class ProgressUseCasesApiTest {
  final InMemoryProgressRepository _repo = InMemoryProgressRepository();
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
  final InMemorySessionStore _store = InMemorySessionStore();
  final FakeProgressSyncGateway _gateway = FakeProgressSyncGateway();
  PlayerProgress? _fetched;
  SyncResult? _syncResult;

  Future<void> given_active_session({AuthSession? session}) async {
    await _store.saveSession(session ?? UseCaseMother.activeSession());
  }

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
    expect(_gateway.fetchCallCount, 1);
  }

  void then_guest_fetch_returns_null_without_calling_gateway() {
    expect(_fetched, isNull);
    expect(_gateway.fetchCallCount, 0);
  }

  void then_progress_synced_to_remote_gateway({
    required String expectedToken,
    required int expectedBestScore,
  }) {
    expect(_syncResult, isNotNull);
    expect(_syncResult!.synced, isTrue);
    expect(_gateway.lastAccessToken, expectedToken);
    expect(_gateway.remoteProgress?.bestScore, expectedBestScore);
  }

  void then_guest_sync_skips_gracefully() {
    expect(_syncResult, isNotNull);
    expect(_syncResult!.synced, isFalse);
    expect(_syncResult!.errorMessage, isNotNull);
    expect(_gateway.upsertCallCount, 0);
  }
}

/// Test API for `RegisterUserUseCase`, `LoginUseCase`, `GetAuthSessionUseCase`,
/// and `LogoutUseCase` (`UC-051`).
final class AuthSessionUseCasesApiTest {
  final InMemorySessionStore _store = InMemorySessionStore();
  final FakeAuthGateway _authGateway = FakeAuthGateway();
  AuthSession? _session;
  final List<Object> _errors = [];

  void given_empty_session_store() {}

  Future<void> given_saved_session({AuthSession? session}) async {
    await _store.saveSession(session ?? UseCaseMother.activeSession());
  }

  Future<void> when_getting_session() async {
    final useCase = GetAuthSessionUseCase(sessionStore: _store);
    _session = await useCase.execute(const NoParams());
  }

  Future<void> when_logging_out() async {
    final useCase = LogoutUseCase(sessionStore: _store);
    await useCase.execute(const NoParams());
  }

  Future<void> when_registering_with(RegistrationCredentials credentials) async {
    final useCase = RegisterUserUseCase(
      authGateway: _authGateway,
      sessionStore: _store,
    );
    try {
      _session = await useCase.execute(credentials);
    } catch (e) {
      _errors.add(e);
    }
  }

  void then_invalid_username_leaves_session_empty() {
    expect(_errors, [AuthFailure.invalidUsername]);
    expect(_store.current, isNull);
  }

  void then_username_is_saved() {
    expect(_session?.username, 'player_01');
    expect(_store.current?.username, 'player_01');
  }

  Future<void> when_logging_in_with(AuthCredentials credentials) async {
    final useCase = LoginUseCase(
      authGateway: _authGateway,
      sessionStore: _store,
    );
    try {
      _session = await useCase.execute(credentials);
    } catch (e) {
      _errors.add(e);
    }
  }

  void then_session_is_returned_and_persisted({
    required String expectedUserId,
    required String expectedAccessToken,
  }) {
    expect(_session, isNotNull);
    expect(_session!.userId, expectedUserId);
    expect(_store.current?.accessToken, expectedAccessToken);
  }

  void then_session_is_present() => expect(_session, isNotNull);

  void then_session_is_null() => expect(_session, isNull);

  void then_argument_error_is_thrown() {
    expect(_errors, isNotEmpty);
    for (final error in _errors) {
      expect(error, isA<ArgumentError>());
    }
  }
}

/// Test API for `GetLevelUseCase` & `ListLevelsUseCase` (`UC-050`).
final class LevelUseCasesApiTest {
  late InMemoryLevelRepository<String> _repo;
  List<LevelDefinition<String>> _listed = const [];
  LevelDefinition<String>? _fetched;

  void given_levels(List<LevelDefinition<String>> levels) {
    _repo = InMemoryLevelRepository<String>(levels);
  }

  Future<void> when_listing_levels(String gameId) async {
    final useCase = ListLevelsUseCase<String>(levels: _repo);
    _listed = await useCase.execute(gameId);
  }

  Future<void> when_getting_level(LevelQuery query) async {
    final useCase = GetLevelUseCase<String>(levels: _repo);
    _fetched = await useCase.execute(query);
  }

  void then_levels_count_is(int expected) =>
      expect(_listed, hasLength(expected));

  void then_fetched_level_matches({
    required String expectedGameId,
    required String expectedLevelId,
    required List<String> expectedPieces,
  }) {
    expect(_fetched, isNotNull);
    expect(_fetched!.gameId, expectedGameId);
    expect(_fetched!.levelId, expectedLevelId);
    expect(_fetched!.pieces, expectedPieces);
  }
}

/// Test API for `GetLeaderboardUseCase` & `SubmitScoreUseCase` (`UC-053`).
final class LeaderboardUseCasesApiTest {
  final InMemorySessionStore _store = InMemorySessionStore();
  final FakeLeaderboardGateway _gateway = FakeLeaderboardGateway();
  List<LeaderboardEntry> _entries = const [];
  Object? _error;

  void given_leaderboard_gateway() {}

  Future<void> given_authenticated_session({AuthSession? session}) async {
    await _store.saveSession(session ?? UseCaseMother.activeSession());
  }

  Future<void> when_submitting_score(ScoreSubmission submission) async {
    final useCase = SubmitScoreUseCase(
      gateway: _gateway,
      sessionStore: _store,
    );
    try {
      await useCase.execute(submission);
    } catch (e) {
      _error = e;
    }
  }

  Future<void> when_querying_leaderboard(LeaderboardQuery query) async {
    final useCase = GetLeaderboardUseCase(gateway: _gateway);
    try {
      _entries = await useCase.execute(query);
    } catch (e) {
      _error = e;
    }
  }

  void then_leaderboard_entries_are_returned({
    required String expectedGameId,
    required String? expectedLevelId,
    required int expectedTopScore,
  }) {
    expect(_gateway.lastQueryGameId, expectedGameId);
    expect(_gateway.lastQueryLevelId, expectedLevelId);
    expect(_entries, hasLength(1));
    expect(_entries.first.score, expectedTopScore);
  }

  void then_score_was_submitted_with_token({
    required String expectedToken,
    required String expectedGameId,
    required int expectedScore,
  }) {
    expect(_error, isNull);
    expect(_gateway.lastAccessToken, expectedToken);
    expect(_gateway.lastSubmission?.gameId, expectedGameId);
    expect(_gateway.lastSubmission?.score, expectedScore);
  }

  void then_argument_error_is_thrown() => expect(_error, isA<ArgumentError>());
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

/// Test API for variant-independent `StartGameUseCase`, `ApplyMoveUseCase`,
/// `UndoMoveUseCase`, and `RedoMoveUseCase`.
final class GameFlowUseCasesApiTest {
  late FakeVariantGameFactory _factory;
  late StartedGame<String, HexCoord, int> _started;
  MoveResult<int>? _appliedResult;
  MoveResult<int>? _redoneResult;
  int? _stateAfterUndo;

  void given_fake_variant_factory() {
    _factory = FakeVariantGameFactory();
  }

  Future<void> given_started_fake_game() async {
    _factory = FakeVariantGameFactory();
    final startGame = StartGameUseCase<String, HexCoord, int, String>(
      factory: _factory,
    );
    _started = await startGame.execute(UseCaseMother.fakeGameRequest());
  }

  Future<void> when_starting_game(StartGameRequest request) async {
    final startGame = StartGameUseCase<String, HexCoord, int, String>(
      factory: _factory,
    );
    _started = await startGame.execute(request);
  }

  Future<void> when_applying_undoing_and_redoing_move(HexCoord move) async {
    final applyMove = ApplyMoveUseCase<String, HexCoord, int>(
      engine: _started.engine,
      history: _started.history,
    );
    final undoMove = UndoMoveUseCase<int>(history: _started.history);
    final redoMove = RedoMoveUseCase<int>(history: _started.history);

    _appliedResult = await applyMove.execute(move);
    await undoMove.execute(const NoParams());
    _stateAfterUndo = _started.engine.session.state;
    _redoneResult = await redoMove.execute(const NoParams());
  }

  void then_engine_and_history_are_initialized({
    required int expectedInitialState,
    required int expectedCellCount,
  }) {
    expect(_started.engine.session.state, expectedInitialState);
    expect(_started.engine.board.cellCount, expectedCellCount);
    expect(_started.history.canUndo, isFalse);
  }

  void then_move_undo_and_redo_are_consistent({
    required HexCoord targetCoord,
    required int expectedStateAfterUndo,
    required int expectedStateAfterRedo,
    required String expectedContent,
  }) {
    expect(_appliedResult?.accepted, isTrue);
    expect(_stateAfterUndo, expectedStateAfterUndo);
    expect(_redoneResult?.accepted, isTrue);
    expect(_started.engine.session.state, expectedStateAfterRedo);
    expect(_started.engine.board.getContent(targetCoord), expectedContent);
  }
}

/// Test API for SOLID AOP `TracingUseCaseDecorator`.
final class TracingUseCaseDecoratorApiTest {
  final InMemoryProgressRepository _repo = InMemoryProgressRepository();
  final InMemoryLogger _logger = InMemoryLogger();
  late TracingUseCaseDecorator<PlayerProgress, void> _decoratedSave;
  late TracingUseCaseDecorator<NoParams, void> _decoratedFailing;
  Object? _error;

  void given_tracing_decorated_save_progress_use_case() {
    _decoratedSave = TracingUseCaseDecorator<PlayerProgress, void>(
      inner: SaveProgressUseCase(repository: _repo),
      logger: _logger,
    );
  }

  void given_tracing_decorated_failing_use_case() {
    _decoratedFailing = TracingUseCaseDecorator<NoParams, void>(
      inner: FailingUseCase(),
      logger: _logger,
    );
  }

  Future<void> when_executing_save_progress(PlayerProgress progress) async {
    await _decoratedSave.execute(progress);
  }

  Future<void> when_executing_failing_use_case() async {
    try {
      await _decoratedFailing.execute(const NoParams());
    } catch (e) {
      _error = e;
    }
  }

  void then_progress_is_saved_and_traced({
    required String gameId,
    required int expectedBestScore,
    required int expectedInfoCount,
  }) {
    expect(_repo.peek(gameId)?.bestScore, expectedBestScore);
    expect(_logger.infoMessages, hasLength(expectedInfoCount));
    expect(_logger.errorMessages, isEmpty);
  }

  void then_error_is_logged_and_state_error_rethrown() {
    expect(_error, isA<StateError>());
    expect(_logger.errorMessages, hasLength(1));
  }
}

/// Test API for `SelectVariantUseCase` (`UC-001`).
final class SelectVariantUseCaseApiTest {
  late SelectVariantUseCase _useCase;
  List<GameVariantDescriptor>? _available;
  GameVariantDescriptor? _selected;
  Object? _error;

  void given_default_variant_catalog() {
    _useCase = SelectVariantUseCase();
  }

  void given_catalog_with_disabled_variant(String disabledGameId) {
    _useCase = SelectVariantUseCase(
      variants: [
        ...defaultGameVariants,
        GameVariantDescriptor(gameId: disabledGameId, enabled: false),
      ],
    );
  }

  void when_listing_available_variants() {
    _available = _useCase.availableVariants;
  }

  Future<void> when_selecting_variant(String gameId) async {
    _selected = null;
    _error = null;
    try {
      _selected = await _useCase.execute(gameId);
    } catch (e) {
      _error = e;
    }
  }

  void then_all_four_variants_are_exposed() {
    expect(
      _available?.map((v) => v.gameId).toList(),
      equals(['hexa-lines', 'hexa-merge', 'hexa-fit', 'hexa-sort']),
    );
  }

  void then_selected_variant_is(String expectedGameId) {
    expect(_error, isNull);
    expect(_selected, isNotNull);
    expect(_selected!.gameId, expectedGameId);
    expect(_selected!.enabled, isTrue);
  }

  void then_state_error_is_thrown() {
    expect(_selected, isNull);
    expect(_error, isA<StateError>());
  }

  void then_argument_error_is_thrown() {
    expect(_selected, isNull);
    expect(_error, isA<ArgumentError>());
  }
}

/// Test API for [HydrateProgressOnAuthUseCase].
final class HydrateProgressOnAuthUseCaseApiTest {
  final InMemoryProgressRepository _local = InMemoryProgressRepository();
  final FakeProgressSyncGateway _remote = FakeProgressSyncGateway();
  final InMemorySessionStore _sessionStore = InMemorySessionStore();

  Future<void> given_local_and_remote_progress({
    AuthSession? session,
    PlayerProgress? localProgress,
    PlayerProgress? remoteProgress,
  }) async {
    if (session != null) {
      await _sessionStore.saveSession(session);
    }
    if (localProgress != null) {
      await _local.save(localProgress);
    }
    _remote.remoteProgress = remoteProgress;
  }

  Future<void> when_hydrating_games(List<String> gameIds) {
    final useCase = HydrateProgressOnAuthUseCase(
      localRepository: _local,
      remoteGateway: _remote,
      sessionStore: _sessionStore,
    );
    return useCase.execute(gameIds);
  }

  void then_local_and_remote_progress_are_merged({
    required String gameId,
    required int expectedBestScore,
    required Set<String> expectedCompletedLevels,
    required Map<String, int> expectedStars,
    required int expectedUpsertCalls,
  }) {
    final saved = _local.peek(gameId);
    expect(saved, isNotNull);
    expect(saved!.bestScore, expectedBestScore);
    expect(saved.completedLevels, expectedCompletedLevels);
    expect(saved.starsByLevel, expectedStars);
    expect(_remote.upsertCallCount, expectedUpsertCalls);
    if (expectedUpsertCalls > 0) {
      expect(_remote.remoteProgress?.bestScore, expectedBestScore);
      expect(_remote.remoteProgress?.completedLevels, expectedCompletedLevels);
    }
  }

  void then_remote_gateway_was_not_called() {
    expect(_remote.fetchCallCount, 0);
    expect(_remote.upsertCallCount, 0);
  }
}

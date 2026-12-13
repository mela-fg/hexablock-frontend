// ignore_for_file: non_constant_identifier_names

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/i_use_case.dart';
import 'package:hexablock_frontend/application/ports/i_level_repository.dart';
import 'package:hexablock_frontend/application/use_cases/apply_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/undo_move_use_case.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/move_result.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/color_stack.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/place_stack_move.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/sort_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/sort_level_catalog.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/sort_state.dart';
import 'package:hexablock_frontend/infrastructure/levels/local_sort_level_repository.dart';

final class _InMemorySortLevelRepository implements ILevelRepository<ColorStack> {
  _InMemorySortLevelRepository(this._levels);

  final Map<String, LevelDefinition<ColorStack>> _levels;

  @override
  Future<LevelDefinition<ColorStack>> get(String gameId, String levelId) async {
    final level = _levels[levelId];
    if (level == null || level.gameId != gameId) {
      throw StateError('Level $levelId not found for $gameId');
    }
    return level;
  }

  @override
  Future<List<LevelDefinition<ColorStack>>> listByGame(String gameId) async {
    return _levels.values.where((level) => level.gameId == gameId).toList();
  }
}

/// Test API encapsulating Given-When-Then steps for Hexa Sort domain & catalog tests.
final class HexaSortApiTest {
  late StartedGame<ColorStack, PlaceStackMove, SortState> _started;
  late ApplyMoveUseCase<ColorStack, PlaceStackMove, SortState> _applyMove;
  late UndoMoveUseCase<SortState> _undoMove;

  MoveResult<SortState>? _lastResult;
  final List<MoveResult<SortState>> _results = [];
  PlayerProgress? _evaluatedProgress;
  Object? _capturedError;

  ColorStack? _inspectedStack;
  ColorStack? _poppedStack;
  ColorStack? _pushedStack;

  List<ColorStack>? _firstSeededTray;
  List<ColorStack>? _secondSeededTray;
  List<LevelDefinition<ColorStack>>? _catalogLevels;
  LevelDefinition<ColorStack>? _roundTrippedLevel;

  void given_color_stack(ColorStack stack) {
    _inspectedStack = stack;
  }

  Future<void> given_started_sort_session({
    required LevelDefinition<ColorStack> level,
    int? seed,
  }) async {
    final repo = _InMemorySortLevelRepository({level.levelId: level});
    final startUseCase =
        StartGameUseCase<ColorStack, PlaceStackMove, SortState, ColorStack>(
      factory: const SortFactory(),
      levels: repo,
    );
    _started = await startUseCase.execute(
      StartGameRequest(
        gameId: 'hexa-sort',
        levelId: level.levelId,
        seed: seed,
      ),
    );
    _applyMove = ApplyMoveUseCase<ColorStack, PlaceStackMove, SortState>(
      engine: _started.engine,
      history: _started.history,
    );
    _undoMove = UndoMoveUseCase<SortState>(history: _started.history);
    _results.clear();
    _lastResult = null;
    _capturedError = null;
  }

  void when_popping_and_pushing_stack({
    required HexColor pushColor,
    required int pushCount,
  }) {
    _poppedStack = _inspectedStack!.popTopGroup();
    _pushedStack = _poppedStack!.pushTopGroup(pushColor, pushCount);
  }

  Future<void> when_applying_move(PlaceStackMove move) async {
    _lastResult = await _applyMove.execute(move);
    _results.add(_lastResult!);
  }

  Future<void> when_applying_moves(List<PlaceStackMove> moves) async {
    for (final move in moves) {
      await when_applying_move(move);
    }
  }

  Future<void> when_attempting_undo() async {
    _capturedError = null;
    try {
      await _undoMove.execute(const NoParams());
    } catch (error) {
      _capturedError = error;
    }
  }

  void when_evaluating_progress() {
    _evaluatedProgress = _started.progressModel.evaluateProgress(
      _started.engine.session,
    );
  }

  Future<void> when_starting_two_sessions_with_same_seed({
    required LevelDefinition<ColorStack> level,
    required int seed,
  }) async {
    final repo = _InMemorySortLevelRepository({level.levelId: level});
    final start =
        StartGameUseCase<ColorStack, PlaceStackMove, SortState, ColorStack>(
      factory: const SortFactory(),
      levels: repo,
    );
    final first = await start.execute(
      StartGameRequest(
        gameId: 'hexa-sort',
        levelId: level.levelId,
        seed: seed,
      ),
    );
    final second = await start.execute(
      StartGameRequest(
        gameId: 'hexa-sort',
        levelId: level.levelId,
        seed: seed,
      ),
    );
    _firstSeededTray = first.engine.session.state.tray;
    _secondSeededTray = second.engine.session.state.tray;
  }

  Future<void> when_loading_and_round_tripping_catalog() async {
    final repo = LocalSortLevelRepository();
    _catalogLevels = await repo.listByGame('hexa-sort');
    final rawJson = _catalogLevels!.map(SortLevelCatalog.toJson).toList();
    final jsonRepo = LocalSortLevelRepository.fromJsonList(rawJson);
    _roundTrippedLevel = await jsonRepo.get('hexa-sort', 'sort-01');
  }

  void then_color_stack_operations_match({
    required HexColor expectedTopColor,
    required int expectedTopCount,
    required int expectedLength,
    required bool expectedUniform,
    required ColorStack expectedAfterPop,
    required ColorStack expectedAfterPush,
  }) {
    expect(_inspectedStack!.topColor, expectedTopColor);
    expect(_inspectedStack!.topCount, expectedTopCount);
    expect(_inspectedStack!.length, expectedLength);
    expect(_inspectedStack!.isUniform, expectedUniform);
    expect(_poppedStack, expectedAfterPop);
    expect(_pushedStack, expectedAfterPush);
  }

  void then_last_move_is_accepted_and_board_holds({
    required Map<HexCoord, ColorStack?> expectedCells,
    int? expectedTrayLength,
    int? expectedGoalsReached,
    int? expectedCascadeSteps,
  }) {
    expect(_lastResult?.accepted, isTrue);
    expectedCells.forEach((coord, expectedStack) {
      expect(
        _started.engine.board.getContent(coord),
        expectedStack,
        reason: 'Unexpected stack at $coord',
      );
    });
    if (expectedTrayLength != null) {
      expect(_started.engine.session.state.tray, hasLength(expectedTrayLength));
    }
    if (expectedGoalsReached != null) {
      expect(
        _started.engine.session.state.goalsReached,
        expectedGoalsReached,
      );
    }
    if (expectedCascadeSteps != null) {
      expect(
        _started.engine.session.state.lastCascadeSteps,
        expectedCascadeSteps,
      );
    }
  }

  void then_all_results_are_rejected_and_board_unchanged({
    required Map<HexCoord, ColorStack?> expectedCells,
    required int expectedTrayLength,
  }) {
    expect(_results, isNotEmpty);
    for (final result in _results) {
      expect(result.accepted, isFalse);
    }
    expectedCells.forEach((coord, expectedStack) {
      expect(_started.engine.board.getContent(coord), expectedStack);
    });
    expect(_started.engine.session.state.tray, hasLength(expectedTrayLength));
  }

  void then_stack_merged_event_was_emitted({
    required int expectedCount,
    required int expectedClearedTiles,
  }) {
    final mergeEvents = _lastResult!.events
        .where((event) => event.type == GameEventType.stackMerged)
        .toList();
    expect(mergeEvents, hasLength(expectedCount));
    expect(
      _started.engine.session.state.lastClearedTiles,
      expectedClearedTiles,
    );
  }

  void then_session_status_is(GameStatus expectedStatus) {
    expect(_started.engine.session.status, expectedStatus);
  }

  void then_session_is_won_with_stars_and_progress({
    required String expectedLevelId,
    required int expectedMinStars,
    required int expectedGoalsReached,
  }) {
    expect(_started.engine.session.status, GameStatus.won);
    expect(_started.engine.session.state.goalsReached, expectedGoalsReached);
    expect(
      _started.engine.session.state.starsEarned,
      greaterThanOrEqualTo(expectedMinStars),
    );
    expect(_started.engine.session.state.score, greaterThan(0));
    expect(_evaluatedProgress, isNotNull);
    expect(_evaluatedProgress!.gameId, 'hexa-sort');
    expect(_evaluatedProgress!.completedLevels, contains(expectedLevelId));
    expect(
      _evaluatedProgress!.starsByLevel[expectedLevelId],
      _started.engine.session.state.starsEarned,
    );
  }

  void then_undo_is_disabled_by_policy() {
    expect(_started.history.canUndo, isFalse);
    expect(_capturedError, isA<StateError>());
  }

  void then_both_seeded_trays_are_identical() {
    expect(_firstSeededTray, isNotNull);
    expect(_firstSeededTray, hasLength(3));
    expect(_firstSeededTray, equals(_secondSeededTray));
  }

  void then_catalog_has_at_least_10_valid_levels_and_round_trips_json() {
    expect(_catalogLevels, isNotNull);
    expect(_catalogLevels!.length, greaterThanOrEqualTo(10));
    for (final level in _catalogLevels!) {
      expect(level.gameId, 'hexa-sort');
      expect(level.shape.size, 19);
      expect((level.goals['targetGoals'] as int?) ?? 0, greaterThan(0));
      for (final placement in SortLevelCatalog.initialBoardOf(level)) {
        expect(level.shape.contains(placement.coord), isTrue);
      }
    }
    expect(_roundTrippedLevel, isNotNull);
    expect(_roundTrippedLevel!.levelId, 'sort-01');
    expect(_roundTrippedLevel!.shape.size, 19);
    expect(_roundTrippedLevel!.goals['targetGoals'], 2);
    expect(_roundTrippedLevel!.pieces, hasLength(3));
  }
}

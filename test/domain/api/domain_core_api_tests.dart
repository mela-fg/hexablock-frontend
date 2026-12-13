// ignore_for_file: non_constant_identifier_names

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/commands/command_history.dart';
import 'package:hexablock_frontend/domain/commands/move_command.dart';
import 'package:hexablock_frontend/domain/contracts/i_undo_policy.dart';
import 'package:hexablock_frontend/domain/engine/game_engine.dart';
import 'package:hexablock_frontend/domain/engine/game_session.dart';
import 'package:hexablock_frontend/domain/engine/game_snapshot.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/move_result.dart';
import 'package:hexablock_frontend/domain/engine/rule_resolution.dart';
import 'package:hexablock_frontend/domain/engine/seeded_random.dart';
import 'package:hexablock_frontend/domain/events/game_event.dart';
import 'package:hexablock_frontend/domain/events/game_event_bus.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_axis.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/geometry/hex_geometry.dart';

import '../doubles/fake_domain_doubles.dart';
import '../mothers/domain_core_mother.dart';

/// Test API for `HexCoord`, `HexGeometry`, and `BoardShape`.
final class HexGeometryApiTest {
  late HexCoord _first;
  late HexCoord _second;
  Set<HexCoord> _coordSet = const {};
  Set<HexCoord> _neighbors = const {};
  HexCoord? _steppedOnce;
  HexCoord? _steppedBack;
  HexCoord? _rotatedOnce;
  HexCoord? _rotatedFull;
  int? _distance;
  BoardShape? _primaryShape;
  BoardShape? _secondaryShape;
  List<HexCoord> _qLine = const [];
  List<HexCoord> _rLine = const [];
  List<HexCoord> _sLine = const [];

  void given_coordinate_pair(HexCoord first, HexCoord second) {
    _first = first;
    _second = second;
  }

  void given_single_coordinate(HexCoord coord) {
    _first = coord;
  }

  void given_board_shape_and_origin(BoardShape shape, HexCoord origin) {
    _primaryShape = shape;
    _first = origin;
  }

  void given_radii_inputs() {}

  void when_inserting_first_into_set() {
    _coordSet = {_first};
  }

  void when_querying_unique_neighbors() {
    _neighbors = HexGeometry.neighbors(_first).toSet();
  }

  void when_stepping_there_and_back(
    HexDirection forward,
    HexDirection backward,
  ) {
    _steppedOnce = HexGeometry.step(_first, forward);
    _steppedBack = HexGeometry.step(_steppedOnce!, backward);
  }

  void when_rotating_one_and_six_steps() {
    _rotatedOnce = HexGeometry.rotate(_first, 1);
    _rotatedFull = HexGeometry.rotate(_first, 6);
  }

  void when_computing_distance() {
    _distance = HexGeometry.distance(_first, _second);
  }

  void when_creating_hexagonal_shapes({
    required int firstRadius,
    required int secondRadius,
  }) {
    _primaryShape = BoardShape.hexagon(firstRadius);
    _secondaryShape = BoardShape.hexagon(secondRadius);
  }

  void when_querying_all_three_axis_lines() {
    _qLine = HexGeometry.axisLine(_primaryShape!, _first, HexAxis.q);
    _rLine = HexGeometry.axisLine(_primaryShape!, _first, HexAxis.r);
    _sLine = HexGeometry.axisLine(_primaryShape!, _first, HexAxis.s);
  }

  void then_coordinates_are_equal_with_derived_s(int expectedS) {
    expect(_first, _second);
    expect(_coordSet.contains(_second), isTrue);
    expect(_first.s, expectedS);
  }

  void then_unique_neighbor_count_is(int expectedCount) {
    expect(_neighbors.length, expectedCount);
  }

  void then_step_reaches_and_returns({
    required HexCoord expectedIntermediate,
    required HexCoord expectedReturn,
  }) {
    expect(_steppedOnce, expectedIntermediate);
    expect(_steppedBack, expectedReturn);
  }

  void then_rotation_matches_60_degrees_and_restores_full_turn(
    HexCoord expectedSingleTurn,
  ) {
    expect(_rotatedOnce, expectedSingleTurn);
    expect(_rotatedFull, _first);
  }

  void then_distance_is(int expectedDistance) {
    expect(_distance, expectedDistance);
  }

  void then_shape_sizes_are({
    required int expectedFirstSize,
    required int expectedSecondSize,
  }) {
    expect(_primaryShape?.size, expectedFirstSize);
    expect(_secondaryShape?.size, expectedSecondSize);
  }

  void then_each_axis_line_has_length(int expectedLength) {
    expect(_qLine.length, expectedLength);
    expect(_rLine.length, expectedLength);
    expect(_sLine.length, expectedLength);
  }
}

/// Test API for `HexBoard<TCell>`.
final class HexBoardApiTest<TCell> {
  late BoardShape _shape;
  late HexBoard<TCell> _board;
  HexBoard<TCell>? _cloned;
  TCell? _observedContent;
  List<HexCoord> _centerNeighbors = const [];
  List<HexCoord> _cornerNeighbors = const [];
  Object? _error;

  void given_hexagon_shape(int radius) {
    _shape = DomainCoreMother.hexagonShape(radius: radius);
  }

  void given_empty_board({int radius = 2}) {
    _shape = DomainCoreMother.hexagonShape(radius: radius);
    _board = HexBoard<TCell>.empty(_shape);
  }

  void given_board_with_cells(Map<HexCoord, TCell> initialCells, {int radius = 2}) {
    given_empty_board(radius: radius);
    initialCells.forEach((coord, value) {
      _board.setContent(coord, value);
    });
  }

  void when_creating_empty_board() {
    _board = HexBoard<TCell>.empty(_shape);
  }

  void when_storing_reading_and_clearing_cell(HexCoord coord, TCell value) {
    _board.setContent(coord, value);
    _observedContent = _board.getContent(coord);
    _board.setContent(coord, null);
  }

  void when_writing_content_at(HexCoord coord, TCell value) {
    try {
      _board.setContent(coord, value);
    } catch (e) {
      _error = e;
    }
  }

  void when_querying_center_and_corner_neighbors({
    required HexCoord center,
    required HexCoord corner,
  }) {
    _centerNeighbors = _board.getNeighbors(center);
    _cornerNeighbors = _board.getNeighbors(corner);
  }

  void when_cloning_and_mutating_both({
    required HexCoord sharedCoord,
    required TCell nextOriginalValue,
    required HexCoord cloneOnlyCoord,
    required TCell cloneOnlyValue,
  }) {
    _cloned = _board.clone();
    _board.setContent(sharedCoord, nextOriginalValue);
    _cloned!.setContent(cloneOnlyCoord, cloneOnlyValue);
  }

  void when_cloning_board() {
    _cloned = _board.clone();
  }

  void then_board_is_empty_with_cell_count(int expectedCount, HexCoord probe) {
    expect(_board.cellCount, expectedCount);
    expect(_board.getCell(probe)!.isEmpty, isTrue);
  }

  void then_content_was_stored_then_cleared(
    HexCoord coord,
    TCell expectedStored,
  ) {
    expect(_observedContent, expectedStored);
    expect(_board.getCell(coord)!.isEmpty, isTrue);
  }

  void then_argument_error_is_thrown() {
    expect(_error, isA<ArgumentError>());
  }

  void then_neighbor_counts_are({
    required int expectedCenterCount,
    required int expectedCornerCount,
  }) {
    expect(_centerNeighbors.length, expectedCenterCount);
    expect(_cornerNeighbors.length, expectedCornerCount);
  }

  void then_original_and_clone_remain_isolated({
    required HexCoord sharedCoord,
    required TCell expectedOriginalValue,
    required TCell expectedCloneValue,
    required HexCoord cloneOnlyCoord,
    required TCell expectedCloneOnlyValue,
  }) {
    expect(_board.getContent(sharedCoord), expectedOriginalValue);
    expect(_cloned!.getContent(sharedCoord), expectedCloneValue);
    expect(_board.getCell(cloneOnlyCoord)!.isEmpty, isTrue);
    expect(_cloned!.getContent(cloneOnlyCoord), expectedCloneOnlyValue);
  }

  void then_clone_preserves_shape_and_contents(
    Map<HexCoord, TCell> expectedCells,
  ) {
    expect(_cloned!.shape, same(_board.shape));
    expect(_cloned!.cellCount, _board.cellCount);
    expectedCells.forEach((coord, value) {
      expect(_cloned!.getContent(coord), value);
    });
  }
}

/// Test API for `CommandHistory` & `IUndoPolicy`.
final class CommandHistoryApiTest {
  late GameEngine<int, HexCoord, int> _engine;
  late CommandHistory<int> _history;
  MoveResult<int>? _lastResult;
  MoveResult<int>? _redoResult;
  int? _afterUndoState;
  int? _afterRedoState;
  Object? _error;

  void given_engine_and_history(IUndoPolicy policy, {List<HexCoord> initialMoves = const []}) {
    _engine = DomainCoreMother.intCommandEngine();
    _history = DomainCoreMother.commandHistory(policy);
    for (final move in initialMoves) {
      _history.execute(MoveCommand(engine: _engine, move: move));
    }
  }

  void when_executing_move(HexCoord coord) {
    _lastResult = _history.execute(MoveCommand(engine: _engine, move: coord));
  }

  void when_attempting_undo() {
    try {
      _history.undo();
    } catch (e) {
      _error = e;
    }
  }

  void when_undoing_move() {
    _history.undo();
  }

  void when_undoing_redoing_and_branching_with_new_move(HexCoord branchMove) {
    _history.undo();
    _afterUndoState = _engine.session.state;
    _redoResult = _history.redo();
    _afterRedoState = _engine.session.state;
    _history.undo();
    _lastResult = _history.execute(
      MoveCommand(engine: _engine, move: branchMove),
    );
  }

  void then_undo_is_disallowed_and_throws_state_error() {
    expect(_history.canUndo, isFalse);
    expect(_history.undoDepth, 0);
    expect(_error, isA<StateError>());
  }

  void then_only_latest_move_was_undone({
    required HexCoord retainedCoord,
    required int expectedRetainedValue,
    required HexCoord clearedCoord,
    required int expectedSessionState,
  }) {
    expect(_history.undoDepth, 0);
    expect(_history.canUndo, isFalse);
    expect(_engine.board.getContent(retainedCoord), expectedRetainedValue);
    expect(_engine.board.getCell(clearedCoord)!.isEmpty, isTrue);
    expect(_engine.session.state, expectedSessionState);
  }

  void then_undo_redo_and_branch_clear_redo_stack({
    required int expectedAfterUndoState,
    required int expectedAfterRedoState,
    required HexCoord branchCoord,
    required int expectedBranchValue,
  }) {
    expect(_afterUndoState, expectedAfterUndoState);
    expect(_redoResult?.accepted, isTrue);
    expect(_afterRedoState, expectedAfterRedoState);
    expect(_history.canRedo, isFalse);
    expect(_engine.board.getContent(branchCoord), expectedBranchValue);
  }

  void then_rejected_move_is_not_recorded({required int expectedUndoDepth}) {
    expect(_lastResult?.accepted, isFalse);
    expect(_history.undoDepth, expectedUndoDepth);
  }
}

/// Test API for generic `GameEngine<TCell, TMove, TState>` using fake cell types
/// and `SeededRandom`.
final class GameEngineApiTest {
  final GameEventBus _bus = GameEventBus();
  final RecordingGameEventListener _listener = RecordingGameEventListener();
  late GameEngine<FakeEngineCell, FakeEngineMove, FakeEngineState> _engine;
  MoveResult<FakeEngineState>? _result;
  Object? _error;
  late SeededRandom _rngA;
  late SeededRandom _rngB;
  List<int> _seqA = const [];
  List<int> _seqB = const [];

  void given_fake_cell_engine({
    bool throwOnResolve = false,
    int winAfterMoves = 99,
    bool paused = false,
    List<FakeEngineMove> preAppliedMoves = const [],
  }) {
    _bus.subscribe(_listener);
    _engine = DomainCoreMother.fakeCellEngine(
      throwOnResolve: throwOnResolve,
      winAfterMoves: winAfterMoves,
      publisher: _bus,
    );
    for (final move in preAppliedMoves) {
      _engine.processMove(move);
    }
    _listener.clear();
    if (paused) {
      _engine.pause();
    }
  }

  void given_two_seeded_random_generators(int seed) {
    _rngA = DomainCoreMother.seededRandom(seed);
    _rngB = DomainCoreMother.seededRandom(seed);
  }

  void when_processing_move(FakeEngineMove move) {
    try {
      _result = _engine.processMove(move);
    } catch (e) {
      _error = e;
    }
  }

  void when_generating_random_sequences({
    required int count,
    required int max,
  }) {
    _seqA = [for (var i = 0; i < count; i++) _rngA.nextInt(max)];
    _seqB = [for (var i = 0; i < count; i++) _rngB.nextInt(max)];
  }

  void then_move_is_accepted_scored_and_events_published({
    required HexCoord target,
    required String expectedTag,
    required int expectedMoves,
    required int expectedScore,
    required List<GameEventType> expectedEvents,
  }) {
    expect(_result?.accepted, isTrue);
    expect(_engine.board.getContent(target)?.tag, expectedTag);
    expect(_engine.session.state.moves, expectedMoves);
    expect(_engine.session.state.score, expectedScore);
    expect(_listener.received.map((e) => e.type).toList(), expectedEvents);
  }

  void then_move_is_rejected_preserving_existing_cell({
    required HexCoord target,
    required String expectedRetainedTag,
    required int expectedMoves,
    required List<GameEventType> expectedEvents,
  }) {
    expect(_result?.accepted, isFalse);
    expect(_result?.errorMessage, isNotNull);
    expect(_engine.board.getContent(target)?.tag, expectedRetainedTag);
    expect(_engine.session.state.moves, expectedMoves);
    expect(_listener.received.map((e) => e.type).toList(), expectedEvents);
  }

  void then_paused_move_is_rejected_and_cell_stays_empty(HexCoord target) {
    expect(_result?.accepted, isFalse);
    expect(_engine.session.status, GameStatus.paused);
    expect(_engine.board.getCell(target)!.isEmpty, isTrue);
  }

  void then_mid_turn_failure_rolls_back_atomically(HexCoord target) {
    expect(_error, isA<StateError>());
    expect(_engine.board.getCell(target)!.isEmpty, isTrue);
    expect(_engine.session.state.moves, 0);
  }

  void then_session_finishes_as_won_with_events(
    List<GameEventType> expectedEvents,
  ) {
    expect(_result?.accepted, isTrue);
    expect(_engine.session.status, GameStatus.won);
    expect(_engine.session.canMove, isFalse);
    expect(_listener.received.map((e) => e.type).toList(), expectedEvents);
  }

  void then_generated_sequences_are_identical() {
    expect(_seqA, _seqB);
  }
}

/// Test API for `GameSession<TState>`.
final class GameSessionApiTest<TState extends Object> {
  late TState _initialState;
  late GameSession<TState> _original;
  GameSession<TState>? _updated;
  GameSession<TState>? _paused;
  GameSession<TState>? _resumed;
  GameSession<TState>? _finished;
  final List<Object> _errors = [];

  void given_initial_state(TState initialState) {
    _initialState = initialState;
  }

  void given_playing_session(TState initialState) {
    _original = DomainCoreMother.playingSession<TState>(initialState);
  }

  void given_paused_session(TState initialState) {
    _original = DomainCoreMother.playingSession<TState>(initialState).pause();
  }

  void given_finished_session(TState initialState, GameStatus terminalStatus) {
    _original = DomainCoreMother.playingSession<TState>(initialState)
        .finish(terminalStatus);
  }

  void when_starting_session() {
    _original = GameSession<TState>.start(_initialState);
  }

  void when_updating_state(TState nextState) {
    try {
      _updated = _original.updateState(nextState);
    } catch (e) {
      _errors.add(e);
    }
  }

  void when_pausing_and_resuming() {
    _paused = _original.pause();
    _resumed = _paused!.resume();
  }

  void when_resuming_session() {
    try {
      _resumed = _original.resume();
    } catch (e) {
      _errors.add(e);
    }
  }

  void when_finishing_with(GameStatus outcome) {
    try {
      _finished = _original.finish(outcome);
    } catch (e) {
      _errors.add(e);
    }
  }

  void then_session_is_playing_with_state(TState expectedState) {
    expect(_original.state, expectedState);
    expect(_original.status, GameStatus.playing);
    expect(_original.canMove, isTrue);
  }

  void then_updated_session_has_new_state_while_original_is_immutable({
    required TState expectedUpdated,
    required TState expectedOriginal,
  }) {
    expect(_updated?.state, expectedUpdated);
    expect(_original.state, expectedOriginal);
  }

  void then_paused_and_resumed_statuses_transition_cleanly() {
    expect(_paused?.status, GameStatus.paused);
    expect(_paused?.canMove, isFalse);
    expect(_resumed?.status, GameStatus.playing);
    expect(_resumed?.canMove, isTrue);
  }

  void then_finished_session_is_terminal(GameStatus expectedStatus) {
    expect(_finished?.status, expectedStatus);
    expect(_finished?.status.isTerminal, isTrue);
    expect(_finished?.canMove, isFalse);
  }

  void then_state_error_is_thrown({int expectedErrorCount = 1}) {
    expect(_errors, hasLength(expectedErrorCount));
    for (final err in _errors) {
      expect(err, isA<StateError>());
    }
  }

  void then_argument_error_is_thrown() {
    expect(_errors, hasLength(1));
    expect(_errors.single, isA<ArgumentError>());
  }
}

/// Test API for `GameSnapshot<TCell, TState>`.
final class GameSnapshotApiTest<TCell, TState extends Object> {
  late HexBoard<TCell> _board;
  late GameSession<TState> _session;
  DateTime? _timestamp;
  late GameSnapshot<TCell, TState> _snapshot;

  void given_board_and_session({
    required HexBoard<TCell> board,
    required GameSession<TState> session,
    Map<HexCoord, TCell> initialCells = const {},
    DateTime? timestamp,
  }) {
    _board = board;
    initialCells.forEach((coord, value) {
      _board.setContent(coord, value);
    });
    _session = session;
    _timestamp = timestamp;
  }

  void when_capturing_snapshot_and_mutating_source_board(
    Map<HexCoord, TCell> postSnapshotMutations,
  ) {
    _snapshot = GameSnapshot<TCell, TState>.capture(
      board: _board,
      session: _session,
      timestamp: _timestamp,
    );
    postSnapshotMutations.forEach((coord, value) {
      _board.setContent(coord, value);
    });
  }

  void when_capturing_snapshot() {
    _snapshot = GameSnapshot<TCell, TState>.capture(
      board: _board,
      session: _session,
      timestamp: _timestamp,
    );
  }

  void then_snapshot_board_remains_isolated({
    required HexCoord retainedCoord,
    required TCell expectedRetainedValue,
    required HexCoord untouchedCoord,
  }) {
    expect(_snapshot.board.getContent(retainedCoord), expectedRetainedValue);
    expect(_snapshot.board.getCell(untouchedCoord)!.isEmpty, isTrue);
  }

  void then_snapshot_preserves_session_and_timestamp(
    DateTime expectedTimestamp,
  ) {
    expect(_snapshot.session, same(_session));
    expect(_snapshot.timestamp, expectedTimestamp);
  }
}

/// Test API for `MoveResult<TState>` & `RuleResolution<TState>`.
final class MoveResultApiTest {
  late GameSession<int> _session;
  List<GameEvent> _events = const [];
  MoveResult<int>? _result;
  RuleResolution<int>? _resolution;
  Object? _mutationError;

  void given_session_and_events({
    required int state,
    List<GameEvent> events = const [],
  }) {
    _session = DomainCoreMother.playingSession<int>(state);
    _events = events;
  }

  void given_resolution_events(List<GameEvent> events) {
    _events = events;
  }

  void when_creating_accepted_move_result() {
    _result = MoveResult<int>.accepted(
      session: _session,
      events: _events,
    );
  }

  void when_creating_rejected_move_result(String reason) {
    _result = MoveResult<int>.rejected(
      session: _session,
      errorMessage: reason,
    );
  }

  void when_creating_rule_resolution_and_attempting_event_mutation({
    required int nextState,
    required int clearedCount,
    required GameEvent illegalAppendedEvent,
  }) {
    _resolution = RuleResolution<int>(
      nextState: nextState,
      events: _events,
      clearedCount: clearedCount,
    );
    try {
      _resolution!.events.add(illegalAppendedEvent);
    } catch (e) {
      _mutationError = e;
    }
  }

  void then_accepted_result_matches({
    required int expectedState,
    required GameEventType expectedEventType,
  }) {
    expect(_result?.accepted, isTrue);
    expect(_result?.session.state, expectedState);
    expect(_result?.events, hasLength(1));
    expect(_result?.events.first.type, expectedEventType);
    expect(_result?.errorMessage, isNull);
  }

  void then_rejected_result_matches({
    required int expectedState,
    required String expectedReason,
  }) {
    expect(_result?.accepted, isFalse);
    expect(_result?.session.state, expectedState);
    expect(_result?.events, isEmpty);
    expect(_result?.errorMessage, expectedReason);
  }

  void then_rule_resolution_is_unmodifiable({
    required int expectedNextState,
    required int expectedClearedCount,
    required int expectedEventCount,
  }) {
    expect(_resolution?.nextState, expectedNextState);
    expect(_resolution?.clearedCount, expectedClearedCount);
    expect(_resolution?.events, hasLength(expectedEventCount));
    expect(_mutationError, isA<UnsupportedError>());
  }
}

// ignore_for_file: non_constant_identifier_names

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/i_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/apply_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/undo_move_use_case.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/commands/undo_policies.dart';
import 'package:hexablock_frontend/domain/engine/game_engine.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/move_result.dart';
import 'package:hexablock_frontend/domain/engine/seeded_random.dart';
import 'package:hexablock_frontend/domain/events/game_event_bus.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_rules.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_scoring_policy.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/slide_move.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/tile_merger.dart';

import '../../../doubles/fake_domain_doubles.dart';
import '../../../doubles/fake_variant_doubles.dart';
import '../mothers/hexa_merge_mother.dart';

/// Test API for Hexa Merge tiles, line merger, 6-direction slides, spawns,
/// end conditions, determinism, and 1-step undo policy.
final class HexaMergeApiTest {
  MergeTile? _tileA;
  MergeTile? _tileB;
  MergeTile? _tileC;
  MergeTile? _mergedTile;
  Object? _error;

  late List<MergeTile?> _inputLine;
  LineMergeOutcome<MergeTile>? _mergeOutcome;

  final GameEventBus _bus = GameEventBus();
  final RecordingGameEventListener _listener = RecordingGameEventListener();
  late GameEngine<MergeTile, SlideMove, MergeState> _engine;
  MoveResult<MergeState>? _lastResult;
  final List<MoveResult<MergeState>> _directionalResults = [];

  StartedGame<MergeTile, SlideMove, MergeState>? _startedA;
  StartedGame<MergeTile, SlideMove, MergeState>? _startedB;
  int _acceptedMovesApplied = 0;

  void given_merge_tiles({
    required MergeTile firstEqual,
    required MergeTile secondEqual,
    required MergeTile different,
  }) {
    _tileA = firstEqual;
    _tileB = secondEqual;
    _tileC = different;
  }

  void given_tile_line(List<MergeTile?> line) {
    _inputLine = line;
  }

  void given_center_tile_for_six_direction_probe() {}

  void given_merge_engine({
    required HexBoard<MergeTile> board,
    required List<int> spawnSequence,
    int seed = 1,
    int targetValue = 2048,
  }) {
    _bus.subscribe(_listener);
    _engine = GameEngine<MergeTile, SlideMove, MergeState>(
      board: board,
      rules: MergeRules(
        pieceSource: FixedMergeTileSource(spawnSequence),
        rng: SeededRandom(seed),
      ),
      scoringPolicy: const MergeScoringPolicy(),
      eventPublisher: _bus,
      initialState: MergeState(
        score: 0,
        targetValue: targetValue,
        seed: seed,
      ),
    );
  }

  void given_merge_factory_with_seed(int seed) {}

  Future<void> given_started_merge_session_with_two_applied_moves({
    required int seed,
  }) async {
    final startUseCase =
        StartGameUseCase<MergeTile, SlideMove, MergeState, MergeTile>(
      factory: MergeFactory(seed: seed),
    );
    _startedA = await startUseCase.execute(
      HexaMergeMother.startRequest(seed: seed),
    );
    final applyMove = ApplyMoveUseCase<MergeTile, SlideMove, MergeState>(
      engine: _startedA!.engine,
      history: _startedA!.history,
    );

    _acceptedMovesApplied = 0;
    for (final dir in [
      ...HexDirection.values,
      ...HexDirection.values.reversed,
    ]) {
      final res = await applyMove.execute(SlideMove(dir));
      if (res.accepted) {
        _acceptedMovesApplied++;
        if (_acceptedMovesApplied == 2) break;
      }
    }
  }

  void when_merging_equal_and_attempting_unequal_merge() {
    _mergedTile = _tileA!.mergeWith(_tileB!);
    try {
      _tileA!.mergeWith(_tileC!);
    } catch (e) {
      _error = e;
    }
  }

  void when_sliding_and_merging_line() {
    const merger = TileMerger<MergeTile>();
    _mergeOutcome = merger.slideAndMerge(_inputLine);
  }

  void when_sliding_from_center_along_all_six_directions() {
    _directionalResults.clear();
    for (final direction in HexDirection.values) {
      final board = HexaMergeMother.boardWithTiles({
        HexaMergeMother.origin(): 2,
      });
      final engine = GameEngine<MergeTile, SlideMove, MergeState>(
        board: board,
        rules: MergeRules(
          pieceSource: FixedMergeTileSource(const [2]),
          rng: SeededRandom(1),
        ),
        scoringPolicy: const MergeScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: MergeState(score: 0, targetValue: 2048, seed: 1),
      );
      _directionalResults.add(engine.processMove(SlideMove(direction)));
    }
  }

  void when_sliding(HexDirection direction) {
    _lastResult = _engine.processMove(SlideMove(direction));
  }

  Future<void> when_starting_two_seeded_sessions_and_sliding_same_direction(
    int seed,
  ) async {
    final startA =
        StartGameUseCase<MergeTile, SlideMove, MergeState, MergeTile>(
      factory: MergeFactory(seed: seed),
    );
    final startB =
        StartGameUseCase<MergeTile, SlideMove, MergeState, MergeTile>(
      factory: MergeFactory(seed: seed),
    );

    _startedA = await startA.execute(HexaMergeMother.startRequest(seed: seed));
    _startedB = await startB.execute(HexaMergeMother.startRequest(seed: seed));

    final validDir = HexDirection.values.firstWhere(
      (d) => _startedA!.engine.processMove(SlideMove(d)).accepted,
    );
    _startedB!.engine.processMove(SlideMove(validDir));
  }

  Future<void> when_undoing_once() async {
    final undoMove = UndoMoveUseCase<MergeState>(history: _startedA!.history);
    await undoMove.execute(const NoParams());
  }

  void then_equal_tiles_merge_and_unequal_throw_argument_error(
    MergeTile expectedMerged,
  ) {
    expect(_tileA!.canMergeWith(_tileB!), isTrue);
    expect(_tileA!.canMergeWith(_tileC!), isFalse);
    expect(_mergedTile, expectedMerged);
    expect(_error, isA<ArgumentError>());
  }

  void then_line_merges_each_pair_at_most_once({
    required List<MergeTile?> expectedLine,
    required List<MergeTile> expectedMergedTiles,
  }) {
    expect(_mergeOutcome?.changed, isTrue);
    expect(_mergeOutcome?.line, expectedLine);
    expect(_mergeOutcome?.mergedTiles, expectedMergedTiles);
  }

  void then_all_six_directional_slides_are_accepted() {
    expect(_directionalResults, hasLength(6));
    for (final result in _directionalResults) {
      expect(result.accepted, isTrue);
    }
  }

  void then_slide_is_rejected_without_spawning({
    required HexCoord retainedCoord,
    required MergeTile expectedTile,
    required int expectedNonEmptyCount,
  }) {
    expect(_lastResult?.accepted, isFalse);
    expect(_engine.board.getContent(retainedCoord), expectedTile);
    expect(_countNonEmptyCells(), expectedNonEmptyCount);
  }

  void then_tiles_merge_score_and_spawn_new_tile({
    required HexCoord mergedCoord,
    required MergeTile expectedMergedTile,
    required int expectedScore,
    required int expectedNonEmptyCount,
  }) {
    expect(_lastResult?.accepted, isTrue);
    expect(_engine.board.getContent(mergedCoord), expectedMergedTile);
    expect(_engine.session.state.score, expectedScore);
    expect(
      _listener.received.where((e) => e.type == GameEventType.tileMerged),
      hasLength(1),
    );
    expect(_countNonEmptyCells(), expectedNonEmptyCount);
  }

  void then_game_finishes_as_won_at({
    required HexCoord targetCoord,
    required MergeTile expectedTargetTile,
  }) {
    expect(_lastResult?.accepted, isTrue);
    expect(_engine.board.getContent(targetCoord), expectedTargetTile);
    expect(_engine.session.status, GameStatus.won);
    expect(_engine.session.canMove, isFalse);
    expect(
      _lastResult!.events.any((e) => e.type == GameEventType.levelCompleted),
      isTrue,
    );
  }

  void then_game_finishes_as_lost() {
    expect(_lastResult?.accepted, isTrue);
    expect(_engine.session.status, GameStatus.lost);
    expect(_engine.session.canMove, isFalse);
    expect(
      _lastResult!.events.any((e) => e.type == GameEventType.gameOver),
      isTrue,
    );
  }

  void then_both_seeded_boards_are_identical() {
    for (final coord in _startedA!.engine.board.shape.coordinates) {
      expect(
        _startedA!.engine.board.getContent(coord),
        _startedB!.engine.board.getContent(coord),
      );
    }
  }

  void then_single_undo_exhausts_history_under_single_step_policy() {
    expect(_acceptedMovesApplied, 2);
    expect(_startedA!.history.canUndo, isFalse);
    expect(_startedA!.history.undoDepth, 0);
    expect(
      const MergeFactory().createUndoPolicy(),
      isA<SingleStepUndoPolicy>(),
    );
  }

  int _countNonEmptyCells() {
    var count = 0;
    for (final coord in _engine.board.shape.coordinates) {
      if (!_engine.board.getCell(coord)!.isEmpty) {
        count++;
      }
    }
    return count;
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/i_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/apply_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/undo_move_use_case.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/contracts/i_game_rules.dart';
import 'package:hexablock_frontend/domain/contracts/i_piece_source.dart';
import 'package:hexablock_frontend/domain/contracts/i_undoable.dart';
import 'package:hexablock_frontend/domain/engine/game_engine.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/seeded_random.dart';
import 'package:hexablock_frontend/domain/events/game_event.dart';
import 'package:hexablock_frontend/domain/events/game_event_bus.dart';
import 'package:hexablock_frontend/domain/events/game_event_listener.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_rules.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_scoring_policy.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/slide_move.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/tile_merger.dart';

final class _FixedTileSource implements IPieceSource<MergeTile> {
  _FixedTileSource(this._values);

  final List<int> _values;
  int _index = 0;

  @override
  bool hasRemaining() => true;

  @override
  List<MergeTile> nextBatch() {
    final value = _values[_index % _values.length];
    _index++;
    return [MergeTile(value)];
  }
}

final class _RecordingListener implements IGameEventListener {
  final List<GameEvent> events = [];

  @override
  void onEvent(GameEvent event) => events.add(event);
}

void main() {
  group('Hexa Merge', () {
    test('should_merge_equal_tiles_and_reject_unequal_tiles_when_using_merge_tile', () {
      // Arrange
      final a = MergeTile(4);
      final b = MergeTile(4);
      final c = MergeTile(8);

      // Act
      final merged = a.mergeWith(b);

      // Assert
      expect(a.canMergeWith(b), isTrue);
      expect(a.canMergeWith(c), isFalse);
      expect(merged, MergeTile(8));
      expect(() => a.mergeWith(c), throwsArgumentError);
    });

    test('should_merge_each_tile_at_most_once_per_slide_when_line_has_four_equal_tiles', () {
      // Arrange
      const merger = TileMerger<MergeTile>();
      final line = <MergeTile?>[
        MergeTile(2),
        MergeTile(2),
        MergeTile(2),
        MergeTile(2),
        null,
      ];

      // Act
      final outcome = merger.slideAndMerge(line);

      // Assert
      expect(outcome.changed, isTrue);
      expect(outcome.line, [MergeTile(4), MergeTile(4), null, null, null]);
      expect(outcome.mergedTiles, [MergeTile(4), MergeTile(4)]);
    });

    test('should_slide_and_merge_tiles_along_all_six_directions_when_move_is_valid', () {
      // Arrange & Act & Assert
      for (final direction in HexDirection.values) {
        final board = HexBoard<MergeTile>.empty(BoardShape.hexagon(2));
        board.setContent(const HexCoord(0, 0), MergeTile(2));
        final engine = GameEngine<MergeTile, SlideMove, MergeState>(
          board: board,
          rules: MergeRules(
            pieceSource: _FixedTileSource([2]),
            rng: SeededRandom(1),
          ),
          scoringPolicy: const MergeScoringPolicy(),
          eventPublisher: GameEventBus(),
          initialState: MergeState(score: 0, targetValue: 2048, seed: 1),
        );

        final result = engine.processMove(SlideMove(direction));
        expect(result.accepted, isTrue);
      }
    });

    test('should_reject_slide_without_spawning_when_board_would_not_change', () {
      // Arrange
      final board = HexBoard<MergeTile>.empty(BoardShape.hexagon(2));
      board.setContent(const HexCoord(2, 0), MergeTile(2));
      final engine = GameEngine<MergeTile, SlideMove, MergeState>(
        board: board,
        rules: MergeRules(
          pieceSource: _FixedTileSource([4]),
          rng: SeededRandom(1),
        ),
        scoringPolicy: const MergeScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: MergeState(score: 0, targetValue: 2048, seed: 1),
      );

      // Act
      final result = engine.processMove(const SlideMove(HexDirection.e));

      // Assert
      expect(result.accepted, isFalse);
      expect(engine.board.getContent(const HexCoord(2, 0)), MergeTile(2));
      var nonEmptyCount = 0;
      for (final coord in engine.board.shape.coordinates) {
        if (!engine.board.getCell(coord)!.isEmpty) nonEmptyCount++;
      }
      expect(nonEmptyCount, 1);
    });

    test('should_spawn_tile_and_score_merge_values_when_slide_succeeds', () {
      // Arrange
      final board = HexBoard<MergeTile>.empty(BoardShape.hexagon(2));
      board.setContent(const HexCoord(-1, 0), MergeTile(4));
      board.setContent(const HexCoord(1, 0), MergeTile(4));
      final bus = GameEventBus();
      final listener = _RecordingListener();
      bus.subscribe(listener);
      final engine = GameEngine<MergeTile, SlideMove, MergeState>(
        board: board,
        rules: MergeRules(
          pieceSource: _FixedTileSource([2]),
          rng: SeededRandom(5),
        ),
        scoringPolicy: const MergeScoringPolicy(),
        eventPublisher: bus,
        initialState: MergeState(score: 0, targetValue: 2048, seed: 5),
      );

      // Act
      final result = engine.processMove(const SlideMove(HexDirection.e));

      // Assert
      expect(result.accepted, isTrue);
      expect(engine.board.getContent(const HexCoord(2, 0)), MergeTile(8));
      expect(engine.session.state.score, 8);
      expect(
        listener.events.where((e) => e.type == GameEventType.tileMerged),
        hasLength(1),
      );
      var nonEmptyCount = 0;
      for (final coord in engine.board.shape.coordinates) {
        if (!engine.board.getCell(coord)!.isEmpty) nonEmptyCount++;
      }
      expect(nonEmptyCount, 2);
    });

    test('should_finish_as_won_when_merge_reaches_target_value', () {
      // Arrange
      final board = HexBoard<MergeTile>.empty(BoardShape.hexagon(2));
      board.setContent(const HexCoord(-1, 0), MergeTile(1024));
      board.setContent(const HexCoord(0, 0), MergeTile(1024));
      final engine = GameEngine<MergeTile, SlideMove, MergeState>(
        board: board,
        rules: MergeRules(
          pieceSource: _FixedTileSource([2]),
          rng: SeededRandom(3),
        ),
        scoringPolicy: const MergeScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: MergeState(score: 0, targetValue: 2048, seed: 3),
      );

      // Act
      final result = engine.processMove(const SlideMove(HexDirection.w));

      // Assert
      expect(result.accepted, isTrue);
      expect(engine.board.getContent(const HexCoord(-2, 0)), MergeTile(2048));
      expect(engine.session.status, GameStatus.won);
      expect(engine.session.canMove, isFalse);
      expect(
        result.events.any((e) => e.type == GameEventType.levelCompleted),
        isTrue,
      );
    });

    test('should_finish_as_lost_when_board_is_full_and_no_adjacent_tiles_can_merge', () {
      // Arrange: 3-color all cells outside r=0 with (2, 4, 8), and fill r=0 so
      // sliding West merges two 16s and leaves unique (32, 64, 128, 256, 512).
      final board = HexBoard<MergeTile>.empty(BoardShape.hexagon(2));
      for (final coord in board.shape.coordinates) {
        if (coord.r == 0) continue;
        final tileValue = switch ((coord.q - coord.r) % 3) {
          0 => 2,
          1 => 4,
          _ => 8,
        };
        board.setContent(coord, MergeTile(tileValue));
      }
      board.setContent(const HexCoord(-2, 0), MergeTile(16));
      board.setContent(const HexCoord(-1, 0), MergeTile(16));
      board.setContent(const HexCoord(0, 0), MergeTile(64));
      board.setContent(const HexCoord(1, 0), MergeTile(128));
      board.setContent(const HexCoord(2, 0), MergeTile(256));

      final engine = GameEngine<MergeTile, SlideMove, MergeState>(
        board: board,
        rules: MergeRules(
          pieceSource: _FixedTileSource([512]),
          rng: SeededRandom(1),
        ),
        scoringPolicy: const MergeScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: MergeState(score: 0, targetValue: 2048, seed: 1),
      );

      // Act
      final result = engine.processMove(const SlideMove(HexDirection.w));

      // Assert
      expect(result.accepted, isTrue);
      expect(engine.session.status, GameStatus.lost);
      expect(engine.session.canMove, isFalse);
      expect(
        result.events.any((e) => e.type == GameEventType.gameOver),
        isTrue,
      );
    });

    test('should_produce_identical_boards_and_spawns_when_using_same_seed', () async {
      // Arrange
      final startA =
          StartGameUseCase<MergeTile, SlideMove, MergeState, MergeTile>(
        factory: const MergeFactory(seed: 777),
      );
      final startB =
          StartGameUseCase<MergeTile, SlideMove, MergeState, MergeTile>(
        factory: const MergeFactory(seed: 777),
      );

      // Act
      final gameA = await startA.execute(
        const StartGameRequest(gameId: 'hexa-merge', seed: 777),
      );
      final gameB = await startB.execute(
        const StartGameRequest(gameId: 'hexa-merge', seed: 777),
      );

      // Pick a direction that is valid on this seeded board
      final validDir = HexDirection.values.firstWhere(
        (d) => gameA.engine.processMove(SlideMove(d)).accepted,
      );
      gameB.engine.processMove(SlideMove(validDir));

      // Assert
      for (final coord in gameA.engine.board.shape.coordinates) {
        expect(
          gameA.engine.board.getContent(coord),
          gameB.engine.board.getContent(coord),
        );
      }
    });

    test('should_allow_exactly_one_undo_step_when_playing_hexa_merge', () async {
      // Arrange
      final startUseCase =
          StartGameUseCase<MergeTile, SlideMove, MergeState, MergeTile>(
        factory: const MergeFactory(seed: 42),
      );
      final started = await startUseCase.execute(
        const StartGameRequest(gameId: 'hexa-merge', seed: 42),
      );
      final applyMove = ApplyMoveUseCase<MergeTile, SlideMove, MergeState>(
        engine: started.engine,
        history: started.history,
      );
      final undoMove = UndoMoveUseCase<MergeState>(history: started.history);

      final movesMade = <HexDirection>[];
      for (final dir in HexDirection.values) {
        final res = await applyMove.execute(SlideMove(dir));
        if (res.accepted) {
          movesMade.add(dir);
          if (movesMade.length == 2) break;
        }
      }
      if (movesMade.length < 2) {
        // Ensure a second move is applied even if board needed a second direction
        for (final dir in HexDirection.values.reversed) {
          final res = await applyMove.execute(SlideMove(dir));
          if (res.accepted) {
            movesMade.add(dir);
            if (movesMade.length == 2) break;
          }
        }
      }

      // Act
      await undoMove.execute(const NoParams());

      // Assert
      final IGameRules<MergeTile, SlideMove, MergeState> rules =
          MergeRules(pieceSource: _FixedTileSource([2]));
      expect(movesMade.length, 2);
      expect(started.history.canUndo, isFalse);
      expect(started.history.undoDepth, 0);
      expect(rules, isA<IUndoable>());
      expect((rules as IUndoable).supportsUndo, isTrue);
    });
  });
}

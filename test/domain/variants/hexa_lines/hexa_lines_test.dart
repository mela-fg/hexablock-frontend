import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/use_cases/apply_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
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
import 'package:hexablock_frontend/domain/geometry/hex_axis.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/pieces/piece_id.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_rules.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_scoring_policy.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/place_piece_move.dart';

final class _FixedPieceSource implements IPieceSource<PolyHexPiece> {
  _FixedPieceSource(this._batches);

  final List<List<PolyHexPiece>> _batches;
  int _index = 0;

  @override
  bool hasRemaining() => true;

  @override
  List<PolyHexPiece> nextBatch() {
    final batch = _batches[_index % _batches.length];
    _index++;
    return batch;
  }
}

final class _EventCollector implements IGameEventListener {
  final List<GameEvent> events = [];

  @override
  void onEvent(GameEvent event) => events.add(event);
}

PolyHexPiece _singleCell(String id, {HexColor color = HexColor.blue}) {
  return PolyHexPiece(
    id: PieceId(id),
    offsets: const [HexCoord(0, 0)],
    color: color,
  );
}

void main() {
  group('Hexa Lines', () {
    test('should_rotate_poly_hex_piece_60_degrees_when_calling_rotate', () {
      // Arrange
      final piece = PolyHexPiece(
        id: const PieceId('bar'),
        offsets: const [HexCoord(0, 0), HexCoord(1, 0)],
        color: HexColor.red,
      );

      // Act
      final rotatedOnce = piece.rotate(1);
      final rotatedFull = piece.rotate(6);

      // Assert
      expect(rotatedOnce.offsets, const [HexCoord(0, 0), HexCoord(0, 1)]);
      expect(rotatedFull.offsets, piece.offsets);
    });

    test('should_place_piece_and_score_placed_cells_when_move_is_valid', () {
      // Arrange
      final p1 = PolyHexPiece(
        id: const PieceId('p1'),
        offsets: const [HexCoord(0, 0), HexCoord(1, 0)],
        color: HexColor.teal,
      );
      final p2 = _singleCell('p2');
      final p3 = _singleCell('p3');
      final source = _FixedPieceSource([
        [p1, p2, p3],
      ]);
      final engine = GameEngine<HexColor, PlacePieceMove, LinesState>(
        board: HexBoard<HexColor>.empty(BoardShape.hexagon(4)),
        rules: LinesRules(pieceSource: source),
        scoringPolicy: const LinesScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: LinesState(
          score: 0,
          combo: 0,
          streak: 0,
          lastPlacedCells: 0,
          tray: source.nextBatch(),
        ),
      );

      // Act
      final result = engine.processMove(
        const PlacePieceMove(pieceId: PieceId('p1'), target: HexCoord(0, 0)),
      );

      // Assert
      expect(result.accepted, isTrue);
      expect(engine.board.getContent(const HexCoord(0, 0)), HexColor.teal);
      expect(engine.board.getContent(const HexCoord(1, 0)), HexColor.teal);
      expect(engine.session.state.score, 20);
      expect(engine.session.state.tray.map((p) => p.id), [p2.id, p3.id]);
    });

    test('should_reject_move_when_piece_overlaps_occupied_cell_or_goes_off_board', () {
      // Arrange
      final p1 = PolyHexPiece(
        id: const PieceId('p1'),
        offsets: const [HexCoord(0, 0), HexCoord(1, 0)],
        color: HexColor.amber,
      );
      final board = HexBoard<HexColor>.empty(BoardShape.hexagon(4));
      board.setContent(const HexCoord(0, 0), HexColor.red);
      final source = _FixedPieceSource([
        [p1],
      ]);
      final engine = GameEngine<HexColor, PlacePieceMove, LinesState>(
        board: board,
        rules: LinesRules(pieceSource: source),
        scoringPolicy: const LinesScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: LinesState(
          score: 0,
          combo: 0,
          streak: 0,
          lastPlacedCells: 0,
          tray: source.nextBatch(),
        ),
      );

      // Act
      final overlapResult = engine.processMove(
        const PlacePieceMove(pieceId: PieceId('p1'), target: HexCoord(0, 0)),
      );
      final offBoardResult = engine.processMove(
        const PlacePieceMove(pieceId: PieceId('p1'), target: HexCoord(4, 0)),
      );

      // Assert
      expect(overlapResult.accepted, isFalse);
      expect(offBoardResult.accepted, isFalse);
      expect(engine.board.getCell(const HexCoord(1, 0))!.isEmpty, isTrue);
    });

    test('should_clear_three_lines_when_piece_completes_all_axes', () {
      // Arrange
      final board = HexBoard<HexColor>.empty(BoardShape.hexagon(2));
      const origin = HexCoord(0, 0);
      for (final axis in HexAxis.values) {
        for (final coord in board.getAxisLine(origin, axis)) {
          if (coord != origin) {
            board.setContent(coord, HexColor.green);
          }
        }
      }
      final keyPiece = _singleCell('key');
      final backupPiece = _singleCell('keep');
      final source = _FixedPieceSource([
        [keyPiece, backupPiece],
      ]);
      final bus = GameEventBus();
      final collector = _EventCollector();
      bus.subscribe(collector);
      final engine = GameEngine<HexColor, PlacePieceMove, LinesState>(
        board: board,
        rules: LinesRules(pieceSource: source),
        scoringPolicy: const LinesScoringPolicy(),
        eventPublisher: bus,
        initialState: LinesState(
          score: 0,
          combo: 0,
          streak: 0,
          lastPlacedCells: 0,
          tray: source.nextBatch(),
        ),
      );

      // Act
      final result = engine.processMove(
        const PlacePieceMove(pieceId: PieceId('key'), target: origin),
      );

      // Assert
      expect(result.accepted, isTrue);
      expect(engine.session.state.combo, 3);
      expect(engine.session.state.streak, 1);
      // 1 cell (10) + 3 lines quadratic combo (3 * 100 * 3 = 900) = 910
      expect(engine.session.state.score, 910);
      for (final axis in HexAxis.values) {
        for (final coord in board.getAxisLine(origin, axis)) {
          expect(engine.board.getCell(coord)!.isEmpty, isTrue);
        }
      }
      expect(
        collector.events.where((e) => e.type == GameEventType.lineCleared),
        hasLength(1),
      );
    });

    test('should_increment_streak_and_reset_when_consecutive_clears_break', () {
      // Arrange
      final board = HexBoard<HexColor>.empty(BoardShape.hexagon(1));
      // Pre-fill top row (r = -1) except (-1+1, -1) -> (1, -1), and bottom row (r = 1) except (-1, 1)
      board.setContent(const HexCoord(0, -1), HexColor.blue);
      board.setContent(const HexCoord(-1, 1), HexColor.blue);
      final p1 = _singleCell('p1');
      final p2 = _singleCell('p2');
      final p3 = _singleCell('p3');
      final source = _FixedPieceSource([
        [p1, p2, p3],
      ]);
      final engine = GameEngine<HexColor, PlacePieceMove, LinesState>(
        board: board,
        rules: LinesRules(pieceSource: source),
        scoringPolicy: const LinesScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: LinesState(
          score: 0,
          combo: 0,
          streak: 0,
          lastPlacedCells: 0,
          tray: source.nextBatch(),
        ),
      );

      // Act: two consecutive single-line clears, then one non-clearing move
      engine.processMove(
        const PlacePieceMove(pieceId: PieceId('p1'), target: HexCoord(1, -1)),
      );
      final streakAfterFirst = engine.session.state.streak;
      engine.processMove(
        const PlacePieceMove(pieceId: PieceId('p2'), target: HexCoord(0, 1)),
      );
      final streakAfterSecond = engine.session.state.streak;
      engine.processMove(
        const PlacePieceMove(pieceId: PieceId('p3'), target: HexCoord(0, 0)),
      );

      // Assert
      expect(streakAfterFirst, 1);
      expect(streakAfterSecond, 2);
      expect(engine.session.state.streak, 0);
    });

    test('should_refill_tray_with_three_pieces_when_last_tray_piece_is_placed', () {
      // Arrange
      final initialBatch = [
        _singleCell('a1'),
        _singleCell('a2'),
        _singleCell('a3'),
      ];
      final refillBatch = [
        _singleCell('b1'),
        _singleCell('b2'),
        _singleCell('b3'),
      ];
      final source = _FixedPieceSource([initialBatch, refillBatch]);
      final engine = GameEngine<HexColor, PlacePieceMove, LinesState>(
        board: HexBoard<HexColor>.empty(BoardShape.hexagon(4)),
        rules: LinesRules(pieceSource: source),
        scoringPolicy: const LinesScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: LinesState(
          score: 0,
          combo: 0,
          streak: 0,
          lastPlacedCells: 0,
          tray: source.nextBatch(),
        ),
      );

      // Act
      engine.processMove(
        const PlacePieceMove(pieceId: PieceId('a1'), target: HexCoord(0, 0)),
      );
      engine.processMove(
        const PlacePieceMove(pieceId: PieceId('a2'), target: HexCoord(1, 0)),
      );
      engine.processMove(
        const PlacePieceMove(pieceId: PieceId('a3'), target: HexCoord(0, 1)),
      );

      // Assert
      expect(
        engine.session.state.tray.map((p) => p.id.value),
        ['b1', 'b2', 'b3'],
      );
    });

    test('should_finish_as_lost_when_no_remaining_tray_piece_fits_on_board', () {
      // Arrange
      final r2Board = HexBoard<HexColor>.empty(BoardShape.hexagon(2));
      for (final coord in r2Board.shape.coordinates) {
        r2Board.setContent(coord, HexColor.purple);
      }
      // Leave sparse empty cells covering every q/r/s line without any
      // horizontal east-west pair so placing at (0, 0) clears 0 lines and
      // leaves no fit for the remaining 2-cell horizontal piece.
      const isolatedEmpty = [
        HexCoord(-2, 0),
        HexCoord(-2, 1),
        HexCoord(-1, 2),
        HexCoord(0, 0),
        HexCoord(0, -2),
        HexCoord(1, 1),
        HexCoord(2, -1),
        HexCoord(2, -2),
      ];
      for (final coord in isolatedEmpty) {
        r2Board.setContent(coord, null);
      }
      final single = _singleCell('single');
      final twoCell = PolyHexPiece(
        id: const PieceId('two'),
        offsets: const [HexCoord(0, 0), HexCoord(1, 0)],
        color: HexColor.red,
      );
      final source = _FixedPieceSource([
        [single, twoCell],
      ]);
      final engine = GameEngine<HexColor, PlacePieceMove, LinesState>(
        board: r2Board,
        rules: LinesRules(pieceSource: source),
        scoringPolicy: const LinesScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: LinesState(
          score: 0,
          combo: 0,
          streak: 0,
          lastPlacedCells: 0,
          tray: source.nextBatch(),
        ),
      );

      // Act
      final result = engine.processMove(
        const PlacePieceMove(pieceId: PieceId('single'), target: HexCoord(0, 0)),
      );

      // Assert
      expect(result.accepted, isTrue);
      expect(engine.session.status, GameStatus.lost);
      expect(engine.session.canMove, isFalse);
      expect(
        result.events.any((e) => e.type == GameEventType.gameOver),
        isTrue,
      );
    });

    test('should_produce_deterministic_session_when_started_with_lines_factory_and_seed', () async {
      // Arrange
      final startA = StartGameUseCase<HexColor, PlacePieceMove, LinesState, PolyHexPiece>(
        factory: const LinesFactory(),
      );
      final startB = StartGameUseCase<HexColor, PlacePieceMove, LinesState, PolyHexPiece>(
        factory: const LinesFactory(),
      );

      // Act
      final gameA = await startA.execute(
        const StartGameRequest(gameId: 'hexa-lines', seed: 12345),
      );
      final gameB = await startB.execute(
        const StartGameRequest(gameId: 'hexa-lines', seed: 12345),
      );

      // Assert
      expect(gameA.engine.board.cellCount, 61);
      expect(gameA.engine.session.state.tray, hasLength(3));
      expect(
        gameA.engine.session.state.tray.map((p) => p.offsets).toList(),
        gameB.engine.session.state.tray.map((p) => p.offsets).toList(),
      );
      expect(
        gameA.engine.session.state.tray.map((p) => p.color).toList(),
        gameB.engine.session.state.tray.map((p) => p.color).toList(),
      );
    });

    test('should_disallow_undo_when_playing_hexa_lines', () async {
      // Arrange
      final startUseCase = StartGameUseCase<HexColor, PlacePieceMove, LinesState, PolyHexPiece>(
        factory: const LinesFactory(),
        rng: SeededRandom(99),
      );
      final started = await startUseCase.execute(
        const StartGameRequest(gameId: 'hexa-lines'),
      );
      final applyMove = ApplyMoveUseCase<HexColor, PlacePieceMove, LinesState>(
        engine: started.engine,
        history: started.history,
      );
      final firstPiece = started.engine.session.state.tray.first;

      // Act
      final result = await applyMove.execute(
        PlacePieceMove(pieceId: firstPiece.id, target: const HexCoord(0, 0)),
      );

      // Assert
      expect(result.accepted, isTrue);
      expect(started.history.canUndo, isFalse);
      expect(started.history.undoDepth, 0);
      expect(
        LinesRules(pieceSource: const LinesFactory().createPieceSource())
            is IUndoable,
        isFalse,
      );
    });
  });
}

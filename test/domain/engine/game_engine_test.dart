import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/contracts/i_game_rules.dart';
import 'package:hexablock_frontend/domain/contracts/i_scoring_policy.dart';
import 'package:hexablock_frontend/domain/engine/game_engine.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/rule_resolution.dart';
import 'package:hexablock_frontend/domain/engine/seeded_random.dart';
import 'package:hexablock_frontend/domain/events/game_event.dart';
import 'package:hexablock_frontend/domain/events/game_event_bus.dart';
import 'package:hexablock_frontend/domain/events/game_event_listener.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';

/// Test-double cell proving [GameEngine] has zero dependency on any real variant.
final class _FakeCell {
  const _FakeCell(this.tag);
  final String tag;
}

final class _FakeMove {
  const _FakeMove(this.target, this.tag);
  final HexCoord target;
  final String tag;
}

final class _FakeState {
  const _FakeState({required this.moves, required this.score});
  final int moves;
  final int score;
}

final class _FakeRules
    implements IGameRules<_FakeCell, _FakeMove, _FakeState> {
  _FakeRules({this.throwOnResolve = false, this.winAfterMoves = 99});

  final bool throwOnResolve;
  final int winAfterMoves;

  @override
  bool isValid(
    HexBoard<_FakeCell> board,
    _FakeMove move,
    _FakeState state,
  ) {
    final cell = board.getCell(move.target);
    return cell != null && cell.isEmpty;
  }

  @override
  _FakeState apply(
    HexBoard<_FakeCell> board,
    _FakeMove move,
    _FakeState state,
  ) {
    board.setContent(move.target, _FakeCell(move.tag));
    return _FakeState(moves: state.moves + 1, score: state.score);
  }

  @override
  RuleResolution<_FakeState> resolve(
    HexBoard<_FakeCell> board,
    _FakeState state,
  ) {
    if (throwOnResolve) {
      throw StateError('Simulated mid-turn resolution failure');
    }
    return RuleResolution<_FakeState>(
      nextState: state,
      events: [
        GameEvent(
          type: GameEventType.lineCleared,
          details: {'moves': state.moves},
        ),
      ],
      clearedCount: 1,
    );
  }

  @override
  GameStatus evaluateEnd(HexBoard<_FakeCell> board, _FakeState state) {
    return state.moves >= winAfterMoves ? GameStatus.won : GameStatus.playing;
  }
}

final class _FakeScoringPolicy implements IScoringPolicy<_FakeState> {
  @override
  _FakeState applyScore(
    _FakeState state,
    RuleResolution<_FakeState> resolution,
  ) {
    return _FakeState(
      moves: state.moves,
      score: state.score + (resolution.clearedCount * 10),
    );
  }
}

final class _RecordingListener implements IGameEventListener {
  final List<GameEvent> received = [];

  @override
  void onEvent(GameEvent event) => received.add(event);
}

void main() {
  group('GameEngine<TCell, TMove, TState> with fake cell', () {
    test('should_apply_score_and_publish_events_when_move_is_valid', () {
      // Arrange
      final bus = GameEventBus();
      final listener = _RecordingListener();
      bus.subscribe(listener);
      final engine = GameEngine<_FakeCell, _FakeMove, _FakeState>(
        board: HexBoard<_FakeCell>.empty(BoardShape.hexagon(1)),
        rules: _FakeRules(),
        scoringPolicy: _FakeScoringPolicy(),
        eventPublisher: bus,
        initialState: const _FakeState(moves: 0, score: 0),
      );

      // Act
      final result = engine.processMove(const _FakeMove(HexCoord(0, 0), 'X'));

      // Assert
      expect(result.accepted, isTrue);
      expect(engine.board.getContent(const HexCoord(0, 0))?.tag, 'X');
      expect(engine.session.state.moves, 1);
      expect(engine.session.state.score, 10);
      expect(listener.received.map((e) => e.type), [GameEventType.lineCleared]);
    });

    test('should_reject_move_without_mutating_board_when_cell_is_occupied', () {
      // Arrange
      final bus = GameEventBus();
      final listener = _RecordingListener();
      bus.subscribe(listener);
      final engine = GameEngine<_FakeCell, _FakeMove, _FakeState>(
        board: HexBoard<_FakeCell>.empty(BoardShape.hexagon(1)),
        rules: _FakeRules(),
        scoringPolicy: _FakeScoringPolicy(),
        eventPublisher: bus,
        initialState: const _FakeState(moves: 0, score: 0),
      );
      engine.processMove(const _FakeMove(HexCoord(0, 0), 'first'));
      listener.received.clear();

      // Act
      final rejected = engine.processMove(
        const _FakeMove(HexCoord(0, 0), 'second'),
      );

      // Assert
      expect(rejected.accepted, isFalse);
      expect(rejected.errorMessage, isNotNull);
      expect(engine.board.getContent(const HexCoord(0, 0))?.tag, 'first');
      expect(engine.session.state.moves, 1);
      expect(
        listener.received.map((e) => e.type),
        [GameEventType.moveRejected],
      );
    });

    test('should_reject_move_when_session_is_paused', () {
      // Arrange
      final engine = GameEngine<_FakeCell, _FakeMove, _FakeState>(
        board: HexBoard<_FakeCell>.empty(BoardShape.hexagon(1)),
        rules: _FakeRules(),
        scoringPolicy: _FakeScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: const _FakeState(moves: 0, score: 0),
      );
      engine.pause();

      // Act
      final result = engine.processMove(const _FakeMove(HexCoord(0, 0), 'X'));

      // Assert
      expect(result.accepted, isFalse);
      expect(engine.session.status, GameStatus.paused);
      expect(engine.board.getCell(const HexCoord(0, 0))!.isEmpty, isTrue);
    });

    test('should_rollback_board_atomically_when_rules_throw_mid_turn', () {
      // Arrange
      final engine = GameEngine<_FakeCell, _FakeMove, _FakeState>(
        board: HexBoard<_FakeCell>.empty(BoardShape.hexagon(1)),
        rules: _FakeRules(throwOnResolve: true),
        scoringPolicy: _FakeScoringPolicy(),
        eventPublisher: GameEventBus(),
        initialState: const _FakeState(moves: 0, score: 0),
      );

      // Act & Assert
      expect(
        () => engine.processMove(const _FakeMove(HexCoord(0, 0), 'boom')),
        throwsStateError,
      );
      expect(engine.board.getCell(const HexCoord(0, 0))!.isEmpty, isTrue);
      expect(engine.session.state.moves, 0);
    });

    test('should_finish_session_and_emit_terminal_event_when_game_is_won', () {
      // Arrange
      final bus = GameEventBus();
      final listener = _RecordingListener();
      bus.subscribe(listener);
      final engine = GameEngine<_FakeCell, _FakeMove, _FakeState>(
        board: HexBoard<_FakeCell>.empty(BoardShape.hexagon(1)),
        rules: _FakeRules(winAfterMoves: 1),
        scoringPolicy: _FakeScoringPolicy(),
        eventPublisher: bus,
        initialState: const _FakeState(moves: 0, score: 0),
      );

      // Act
      final result = engine.processMove(const _FakeMove(HexCoord(0, 0), 'win'));

      // Assert
      expect(result.accepted, isTrue);
      expect(engine.session.status, GameStatus.won);
      expect(engine.session.canMove, isFalse);
      expect(
        listener.received.map((e) => e.type),
        [GameEventType.lineCleared, GameEventType.levelCompleted],
      );
    });

    test('should_produce_identical_sequence_when_seeded_random_uses_same_seed', () {
      // Arrange
      final rngA = SeededRandom(42);
      final rngB = SeededRandom(42);

      // Act
      final seqA = [for (var i = 0; i < 5; i++) rngA.nextInt(100)];
      final seqB = [for (var i = 0; i < 5; i++) rngB.nextInt(100)];

      // Assert
      expect(seqA, seqB);
    });
  });
}

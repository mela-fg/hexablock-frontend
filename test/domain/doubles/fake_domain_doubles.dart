import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/contracts/i_game_rules.dart';
import 'package:hexablock_frontend/domain/contracts/i_scoring_policy.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/rule_resolution.dart';
import 'package:hexablock_frontend/domain/events/game_event.dart';
import 'package:hexablock_frontend/domain/events/game_event_listener.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';

/// Test-double cell proving [GameEngine] has zero dependency on any concrete variant.
final class FakeEngineCell {
  const FakeEngineCell(this.tag);

  final String tag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is FakeEngineCell && other.tag == tag);

  @override
  int get hashCode => tag.hashCode;
}

/// Test-double move payload for generic [GameEngine] verification.
final class FakeEngineMove {
  const FakeEngineMove(this.target, this.tag);

  final HexCoord target;
  final String tag;
}

/// Immutable test-double state for generic [GameEngine] verification.
final class FakeEngineState {
  const FakeEngineState({required this.moves, required this.score});

  final int moves;
  final int score;
}

/// Configurable fake rules exercising validation, atomic rollback, and win conditions.
final class FakeEngineRules
    implements IGameRules<FakeEngineCell, FakeEngineMove, FakeEngineState> {
  FakeEngineRules({this.throwOnResolve = false, this.winAfterMoves = 99});

  final bool throwOnResolve;
  final int winAfterMoves;

  @override
  bool isValid(
    HexBoard<FakeEngineCell> board,
    FakeEngineMove move,
    FakeEngineState state,
  ) {
    final cell = board.getCell(move.target);
    return cell != null && cell.isEmpty;
  }

  @override
  FakeEngineState apply(
    HexBoard<FakeEngineCell> board,
    FakeEngineMove move,
    FakeEngineState state,
  ) {
    board.setContent(move.target, FakeEngineCell(move.tag));
    return FakeEngineState(moves: state.moves + 1, score: state.score);
  }

  @override
  RuleResolution<FakeEngineState> resolve(
    HexBoard<FakeEngineCell> board,
    FakeEngineState state,
  ) {
    if (throwOnResolve) {
      throw StateError('Simulated mid-turn resolution failure');
    }
    return RuleResolution<FakeEngineState>(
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
  GameStatus evaluateEnd(
    HexBoard<FakeEngineCell> board,
    FakeEngineState state,
  ) {
    return state.moves >= winAfterMoves ? GameStatus.won : GameStatus.playing;
  }
}

/// Fake scoring policy awarding 10 points per cleared count.
final class FakeEngineScoringPolicy implements IScoringPolicy<FakeEngineState> {
  @override
  FakeEngineState applyScore(
    FakeEngineState state,
    RuleResolution<FakeEngineState> resolution,
  ) {
    return FakeEngineState(
      moves: state.moves,
      score: state.score + (resolution.clearedCount * 10),
    );
  }
}

/// Simple integer cell rules used to test [CommandHistory] and [MoveCommand] in isolation.
final class FakeIntCellRules implements IGameRules<int, HexCoord, int> {
  @override
  bool isValid(HexBoard<int> board, HexCoord move, int state) =>
      board.getCell(move)?.isEmpty ?? false;

  @override
  int apply(HexBoard<int> board, HexCoord move, int state) {
    board.setContent(move, state + 1);
    return state + 1;
  }

  @override
  RuleResolution<int> resolve(HexBoard<int> board, int state) =>
      RuleResolution<int>(nextState: state);

  @override
  GameStatus evaluateEnd(HexBoard<int> board, int state) => GameStatus.playing;
}

/// Identity integer scoring policy for [CommandHistory] tests.
final class FakeIdentityIntScoring implements IScoringPolicy<int> {
  @override
  int applyScore(int state, RuleResolution<int> resolution) => state;
}

/// In-memory event listener capturing published [GameEvent] instances.
final class RecordingGameEventListener implements IGameEventListener {
  final List<GameEvent> received = [];

  void clear() => received.clear();

  @override
  void onEvent(GameEvent event) => received.add(event);
}

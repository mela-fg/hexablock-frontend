import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/commands/command_history.dart';
import 'package:hexablock_frontend/domain/commands/undo_policies.dart';
import 'package:hexablock_frontend/domain/contracts/i_undo_policy.dart';
import 'package:hexablock_frontend/domain/engine/game_engine.dart';
import 'package:hexablock_frontend/domain/engine/game_session.dart';
import 'package:hexablock_frontend/domain/engine/seeded_random.dart';
import 'package:hexablock_frontend/domain/events/game_event.dart';
import 'package:hexablock_frontend/domain/events/game_event_bus.dart';
import 'package:hexablock_frontend/domain/events/game_event_publisher.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';

import '../doubles/fake_domain_doubles.dart';

/// Object Mother providing reusable fixtures for pure Layer 1 domain tests.
abstract final class DomainCoreMother {
  static HexCoord origin() => const HexCoord(0, 0);

  static HexCoord coord(int q, int r) => HexCoord(q, r);

  static BoardShape hexagonShape({int radius = 2}) =>
      BoardShape.hexagon(radius);

  static HexBoard<T> emptyBoard<T>({int radius = 2}) =>
      HexBoard<T>.empty(BoardShape.hexagon(radius));

  static GameSession<T> playingSession<T extends Object>(T initialState) =>
      GameSession<T>.start(initialState);

  static GameEvent lineClearedEvent({int lines = 2}) => GameEvent(
        type: GameEventType.lineCleared,
        timestamp: DateTime.utc(2026, 12, 3, 10, 30),
        details: {'lines': lines},
      );

  static GameEvent tileMergedEvent() => GameEvent(
        type: GameEventType.tileMerged,
        timestamp: DateTime.utc(2026, 12, 3, 10, 30),
      );

  static GameEvent gameOverEvent() => GameEvent(
        type: GameEventType.gameOver,
        timestamp: DateTime.utc(2026, 12, 3, 10, 30),
      );

  static DateTime fixedUtcTimestamp() => DateTime.utc(2026, 12, 3, 10, 30);

  static IUndoPolicy noUndoPolicy() => const NoUndoPolicy();

  static IUndoPolicy singleStepUndoPolicy() => const SingleStepUndoPolicy();

  static IUndoPolicy unlimitedUndoPolicy() => const UnlimitedUndoPolicy();

  static GameEngine<int, HexCoord, int> intCommandEngine({int radius = 1}) {
    return GameEngine<int, HexCoord, int>(
      board: HexBoard<int>.empty(BoardShape.hexagon(radius)),
      rules: FakeIntCellRules(),
      scoringPolicy: FakeIdentityIntScoring(),
      eventPublisher: GameEventBus(),
      initialState: 0,
    );
  }

  static CommandHistory<int> commandHistory(IUndoPolicy policy) =>
      CommandHistory<int>(policy: policy);

  static GameEngine<FakeEngineCell, FakeEngineMove, FakeEngineState>
      fakeCellEngine({
    int radius = 1,
    bool throwOnResolve = false,
    int winAfterMoves = 99,
    IGameEventPublisher? publisher,
  }) {
    return GameEngine<FakeEngineCell, FakeEngineMove, FakeEngineState>(
      board: HexBoard<FakeEngineCell>.empty(BoardShape.hexagon(radius)),
      rules: FakeEngineRules(
        throwOnResolve: throwOnResolve,
        winAfterMoves: winAfterMoves,
      ),
      scoringPolicy: FakeEngineScoringPolicy(),
      eventPublisher: publisher ?? GameEventBus(),
      initialState: const FakeEngineState(moves: 0, score: 0),
    );
  }

  static FakeEngineMove fakeMove({
    HexCoord target = const HexCoord(0, 0),
    String tag = 'X',
  }) =>
      FakeEngineMove(target, tag);

  static SeededRandom seededRandom(int seed) => SeededRandom(seed);
}

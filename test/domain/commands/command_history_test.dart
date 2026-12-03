import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/commands/command_history.dart';
import 'package:hexablock_frontend/domain/commands/move_command.dart';
import 'package:hexablock_frontend/domain/commands/undo_policies.dart';
import 'package:hexablock_frontend/domain/contracts/i_game_rules.dart';
import 'package:hexablock_frontend/domain/contracts/i_scoring_policy.dart';
import 'package:hexablock_frontend/domain/engine/game_engine.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/rule_resolution.dart';
import 'package:hexablock_frontend/domain/events/game_event_bus.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';

final class _CellRules implements IGameRules<int, HexCoord, int> {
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

final class _IdentityScoring implements IScoringPolicy<int> {
  @override
  int applyScore(int state, RuleResolution<int> resolution) => state;
}

GameEngine<int, HexCoord, int> _createEngine() {
  return GameEngine<int, HexCoord, int>(
    board: HexBoard<int>.empty(BoardShape.hexagon(1)),
    rules: _CellRules(),
    scoringPolicy: _IdentityScoring(),
    eventPublisher: GameEventBus(),
    initialState: 0,
  );
}

void main() {
  group('CommandHistory & IUndoPolicy', () {
    test('should_disallow_undo_when_using_no_undo_policy', () {
      // Arrange
      final engine = _createEngine();
      final history = CommandHistory<int>(policy: const NoUndoPolicy());

      // Act
      history.execute(MoveCommand(engine: engine, move: const HexCoord(0, 0)));

      // Assert
      expect(history.canUndo, isFalse);
      expect(history.undoDepth, 0);
      expect(() => history.undo(), throwsStateError);
    });

    test('should_keep_only_latest_move_when_using_single_step_undo_policy', () {
      // Arrange
      final engine = _createEngine();
      final history = CommandHistory<int>(policy: const SingleStepUndoPolicy());
      history.execute(MoveCommand(engine: engine, move: const HexCoord(0, 0)));
      history.execute(MoveCommand(engine: engine, move: const HexCoord(1, 0)));

      // Act
      history.undo();

      // Assert
      expect(history.undoDepth, 0);
      expect(history.canUndo, isFalse);
      expect(engine.board.getContent(const HexCoord(0, 0)), 1);
      expect(engine.board.getCell(const HexCoord(1, 0))!.isEmpty, isTrue);
      expect(engine.session.state, 1);
    });

    test('should_undo_redo_and_clear_redo_on_new_move_when_unlimited', () {
      // Arrange
      final engine = _createEngine();
      final history = CommandHistory<int>(policy: const UnlimitedUndoPolicy());
      history.execute(MoveCommand(engine: engine, move: const HexCoord(0, 0)));
      history.execute(MoveCommand(engine: engine, move: const HexCoord(1, 0)));

      // Act
      history.undo();
      final afterUndoState = engine.session.state;
      final redoResult = history.redo();
      final afterRedoState = engine.session.state;
      history.undo();
      history.execute(MoveCommand(engine: engine, move: const HexCoord(0, 1)));

      // Assert
      expect(afterUndoState, 1);
      expect(redoResult.accepted, isTrue);
      expect(afterRedoState, 2);
      expect(history.canRedo, isFalse);
      expect(engine.board.getContent(const HexCoord(0, 1)), 2);
    });

    test('should_ignore_rejected_move_when_recording_history', () {
      // Arrange
      final engine = _createEngine();
      final history = CommandHistory<int>(policy: const UnlimitedUndoPolicy());
      history.execute(MoveCommand(engine: engine, move: const HexCoord(0, 0)));

      // Act
      final rejected = history.execute(
        MoveCommand(engine: engine, move: const HexCoord(0, 0)),
      );

      // Assert
      expect(rejected.accepted, isFalse);
      expect(history.undoDepth, 1);
    });
  });
}

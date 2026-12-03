
import '../board/hex_board.dart';
import 'game_rules.dart';
import 'game_session.dart';
import 'game_status.dart';
import 'move_result.dart';

/// Generic engine shared by all HexaBlock game variants.
///
/// TCell: type stored in each board cell.
/// TMove: type representing a player move.
/// TState: variant-specific game state.
///
/// The engine delegates game-specific behavior to IGameRules.
final class GameEngine<TCell, TMove, TState extends Object> {
  GameEngine({
    required HexBoard<TCell> board,
    required GameSession<TState> session,
    required IGameRules<TCell, TMove, TState> rules,
  })  : _board = board.copy(),
        _session = session,
        _rules = rules;

  HexBoard<TCell> _board;
  GameSession<TState> _session;

  final IGameRules<TCell, TMove, TState> _rules;

  /// Returns a copy to prevent external board modifications.
  HexBoard<TCell> get board => _board.copy();

  GameSession<TState> get session => _session;

  /// Processes one move using the injected game rules.
  MoveResult<TState> processMove(TMove move) {
    // 1. Check whether the session accepts moves.
    if (!_session.canMove) {
      return MoveResult<TState>.rejected(
        _session,
        'Game is not playing.',
      );
    }

    // 2. Work on a copy, not the current board.
    final workingBoard = _board.copy();

    // 3. Validate the move.
    if (!_rules.isValid(
      workingBoard,
      move,
      _session.state,
    )) {
      return MoveResult<TState>.rejected(
        _session,
        'Invalid move.',
      );
    }

    // 4. Apply the game-specific move.
    final appliedState = _rules.apply(
      workingBoard,
      move,
      _session.state,
    );

    // 5. Resolve effects triggered by the move.
    final resolution = _rules.resolve(
      workingBoard,
      appliedState,
    );

    final resolvedState = resolution.nextState;

    // 6. Evaluate whether the game continues or ends.
    final nextStatus = _rules.evaluateEnd(
      workingBoard,
      resolvedState,
    );

    if (nextStatus != GameStatus.playing &&
        !nextStatus.isTerminal) {
      throw StateError(
        'Game rules returned an invalid turn status: $nextStatus',
      );
    }

    // 7. Prepare the next immutable session.
    var nextSession = _session.updateState(resolvedState);

    if (nextStatus.isTerminal) {
      nextSession = nextSession.finish(nextStatus);
    }

    // 8. Commit changes only after successful resolution.
    _board = workingBoard;
    _session = nextSession;

    return MoveResult<TState>.accepted(nextSession);
  }

  /// Pauses the current session.
  void pause() {
    _session = _session.pause();
  }

  /// Resumes a paused session.
  void resume() {
    _session = _session.resume();
  }
}

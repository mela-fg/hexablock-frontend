import '../board/hex_board.dart';
import '../contracts/i_game_rules.dart';
import '../contracts/i_scoring_policy.dart';
import '../events/game_event.dart';
import '../events/game_event_publisher.dart';
import '../events/game_event_type.dart';
import 'game_session.dart';
import 'game_snapshot.dart';
import 'game_status.dart';
import 'move_result.dart';

/// Variant-agnostic turn orchestrator shared across all HexaBlock games.
///
/// Instantiated per session via [IGameFactory] rather than as a global Singleton.
final class GameEngine<TCell, TMove, TState extends Object> {
  GameEngine({
    required HexBoard<TCell> board,
    required IGameRules<TCell, TMove, TState> rules,
    required IScoringPolicy<TState> scoringPolicy,
    required IGameEventPublisher eventPublisher,
    required TState initialState,
  })  : _board = board,
        _rules = rules,
        _scoringPolicy = scoringPolicy,
        _eventPublisher = eventPublisher,
        _session = GameSession<TState>.start(initialState);

  HexBoard<TCell> _board;
  final IGameRules<TCell, TMove, TState> _rules;
  final IScoringPolicy<TState> _scoringPolicy;
  final IGameEventPublisher _eventPublisher;
  GameSession<TState> _session;

  HexBoard<TCell> get board => _board;
  GameSession<TState> get session => _session;

  void pause() {
    _session = _session.pause();
  }

  void resume() {
    _session = _session.resume();
  }

  /// Captures an isolated snapshot of the current board and session.
  GameSnapshot<TCell, TState> snapshot({DateTime? timestamp}) {
    return GameSnapshot<TCell, TState>.capture(
      board: _board,
      session: _session,
      timestamp: timestamp,
    );
  }

  /// Restores a previously captured snapshot without mutating the snapshot itself.
  void restore(GameSnapshot<TCell, TState> snapshot) {
    _board = snapshot.board.clone();
    _session = snapshot.session;
  }

  /// Validates, atomically applies, resolves, scores, and evaluates a move.
  MoveResult<TState> processMove(TMove move) {
    if (!_session.canMove) {
      return _rejectMove(
        'Cannot process move while session status is ${_session.status.name}.',
      );
    }

    if (!_rules.isValid(_board, move, _session.state)) {
      return _rejectMove('Move rejected by variant rules.');
    }

    // Mutate a cloned board so an exception mid-turn never leaves partial state.
    final workingBoard = _board.clone();
    final appliedState = _rules.apply(workingBoard, move, _session.state);
    final resolution = _rules.resolve(workingBoard, appliedState);
    final scoredState = _scoringPolicy.applyScore(
      resolution.nextState,
      resolution,
    );
    final nextStatus = _rules.evaluateEnd(workingBoard, scoredState);

    final events = List<GameEvent>.of(resolution.events);
    var nextSession = _session.updateState(scoredState);
    if (nextStatus.isTerminal) {
      nextSession = nextSession.finish(nextStatus);
      events.add(
        GameEvent(
          type: nextStatus == GameStatus.won
              ? GameEventType.levelCompleted
              : GameEventType.gameOver,
        ),
      );
    }

    _board = workingBoard;
    _session = nextSession;
    for (final event in events) {
      _eventPublisher.publish(event);
    }

    return MoveResult<TState>.accepted(
      session: _session,
      events: events,
    );
  }

  MoveResult<TState> _rejectMove(String reason) {
    final event = GameEvent(
      type: GameEventType.moveRejected,
      details: {'reason': reason},
    );
    _eventPublisher.publish(event);
    return MoveResult<TState>.rejected(
      session: _session,
      errorMessage: reason,
      events: [event],
    );
  }
}

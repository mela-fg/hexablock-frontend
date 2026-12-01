import 'game_status.dart';

/// Immutable lifecycle wrapper around a variant-specific state.
///
/// TState must be non-nullable. Concrete game states should
/// also be immutable to support reliable undo/redo snapshots.
final class GameSession<TState extends Object> {
  const GameSession.start(TState initialState)
      : state = initialState,
        status = GameStatus.playing;

  const GameSession._(this.state, this.status);

  final TState state;
  final GameStatus status;

  bool get canMove => status == GameStatus.playing;

  /// Returns a new session with an updated game state.
  GameSession<TState> updateState(TState nextState) {
    _ensurePlaying();
    return GameSession<TState>._(nextState, status);
  }

  GameSession<TState> pause() {
    _ensurePlaying();
    return GameSession<TState>._(
      state,
      GameStatus.paused,
    );
  }

  GameSession<TState> resume() {
    if (status != GameStatus.paused) {
      throw StateError('Only a paused game can resume.');
    }

    return GameSession<TState>._(
      state,
      GameStatus.playing,
    );
  }

  GameSession<TState> finish(GameStatus outcome) {
    if (!outcome.isTerminal) {
      throw ArgumentError.value(
        outcome,
        'outcome',
        'Expected won or lost',
      );
    }

    _ensurePlaying();

    return GameSession<TState>._(state, outcome);
  }

  void _ensurePlaying() {
    if (!canMove) {
      throw StateError(
        'Game session is not playing: $status',
      );
    }
  }
}

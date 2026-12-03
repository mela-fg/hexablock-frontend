import '../engine/game_engine.dart';
import '../engine/game_snapshot.dart';
import '../engine/move_result.dart';
import 'i_game_command.dart';

/// Encapsulates a single player move with before/after snapshots for deterministic undo/redo.
final class MoveCommand<TCell, TMove, TState extends Object>
    implements IGameCommand<TState> {
  MoveCommand({
    required GameEngine<TCell, TMove, TState> engine,
    required TMove move,
  })  : _engine = engine,
        _move = move;

  final GameEngine<TCell, TMove, TState> _engine;
  final TMove _move;

  GameSnapshot<TCell, TState>? _before;
  GameSnapshot<TCell, TState>? _after;
  MoveResult<TState>? _result;

  @override
  MoveResult<TState> execute() {
    _before = _engine.snapshot();
    final result = _engine.processMove(_move);
    _result = result;
    if (result.accepted) {
      _after = _engine.snapshot();
    }
    return result;
  }

  @override
  void undo() {
    if (_before == null || !(_result?.accepted ?? false)) {
      throw StateError('Cannot undo a move that was not accepted.');
    }
    _engine.restore(_before!);
  }

  @override
  MoveResult<TState> redo() {
    if (_after == null || _result == null || !_result!.accepted) {
      throw StateError('Cannot redo a move that was not accepted.');
    }
    _engine.restore(_after!);
    return _result!;
  }
}

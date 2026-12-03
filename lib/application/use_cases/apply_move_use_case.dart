import '../../domain/commands/command_history.dart';
import '../../domain/commands/move_command.dart';
import '../../domain/engine/game_engine.dart';
import '../../domain/engine/move_result.dart';
import '../i_use_case.dart';

/// Executes a player move through [CommandHistory] so undo/redo stay consistent.
final class ApplyMoveUseCase<TCell, TMove, TState extends Object>
    implements IUseCase<TMove, MoveResult<TState>> {
  ApplyMoveUseCase({
    required GameEngine<TCell, TMove, TState> engine,
    required CommandHistory<TState> history,
  })  : _engine = engine,
        _history = history;

  final GameEngine<TCell, TMove, TState> _engine;
  final CommandHistory<TState> _history;

  @override
  Future<MoveResult<TState>> execute(TMove request) async {
    final command = MoveCommand<TCell, TMove, TState>(
      engine: _engine,
      move: request,
    );
    return _history.execute(command);
  }
}

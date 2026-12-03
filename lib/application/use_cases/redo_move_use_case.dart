import '../../domain/commands/command_history.dart';
import '../../domain/engine/move_result.dart';
import '../i_use_case.dart';

/// Reapplies the most recently undone move via [CommandHistory].
final class RedoMoveUseCase<TState extends Object>
    implements IUseCase<NoParams, MoveResult<TState>> {
  RedoMoveUseCase({required CommandHistory<TState> history}) : _history = history;

  final CommandHistory<TState> _history;

  @override
  Future<MoveResult<TState>> execute(NoParams request) async {
    return _history.redo();
  }
}

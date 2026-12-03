import '../../domain/commands/command_history.dart';
import '../i_use_case.dart';

/// Undoes the last executed move via [CommandHistory].
final class UndoMoveUseCase<TState extends Object>
    implements IUseCase<NoParams, void> {
  UndoMoveUseCase({required CommandHistory<TState> history}) : _history = history;

  final CommandHistory<TState> _history;

  @override
  Future<void> execute(NoParams request) async {
    _history.undo();
  }
}

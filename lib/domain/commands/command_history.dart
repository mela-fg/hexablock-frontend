import '../contracts/i_undo_policy.dart';
import '../engine/move_result.dart';
import 'i_game_command.dart';

/// Tracks executed commands and enforces the variant's [IUndoPolicy].
final class CommandHistory<TState extends Object> {
  CommandHistory({required IUndoPolicy policy}) : _policy = policy;

  final IUndoPolicy _policy;
  final List<IGameCommand<TState>> _undoStack = [];
  final List<IGameCommand<TState>> _redoStack = [];

  bool get canUndo => _policy.canUndo(_undoStack.length);
  bool get canRedo => _redoStack.isNotEmpty;
  int get undoDepth => _undoStack.length;
  int get redoDepth => _redoStack.length;

  MoveResult<TState> execute(IGameCommand<TState> command) {
    final result = command.execute();
    if (!result.accepted) {
      return result;
    }

    _redoStack.clear();
    final limit = _policy.maxHistoryDepth;
    if (limit == null || limit > 0) {
      _undoStack.add(command);
      if (limit != null && _undoStack.length > limit) {
        _undoStack.removeAt(0);
      }
    }
    return result;
  }

  void undo() {
    if (!canUndo) {
      throw StateError('Undo is not available under current policy or stack.');
    }
    final command = _undoStack.removeLast();
    command.undo();
    _redoStack.add(command);
  }

  MoveResult<TState> redo() {
    if (!canRedo) {
      throw StateError('Redo is not available when redo stack is empty.');
    }
    final command = _redoStack.removeLast();
    final result = command.redo();
    _undoStack.add(command);
    return result;
  }
}

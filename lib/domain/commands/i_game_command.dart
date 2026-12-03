import '../engine/move_result.dart';

/// Command contract encapsulating an executable, undoable, and redoable turn.
abstract interface class IGameCommand<TState extends Object> {
  MoveResult<TState> execute();
  void undo();
  MoveResult<TState> redo();
}

/// ISP capability marker for variants or rules that support undo/redo.
abstract interface class IUndoable {
  bool get supportsUndo;
}

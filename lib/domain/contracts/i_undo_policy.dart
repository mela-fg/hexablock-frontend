/// Policy controlling how many moves a variant allows undoing.
abstract interface class IUndoPolicy {
  bool canUndo(int historyDepth);
  int? get maxHistoryDepth;
}

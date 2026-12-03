import '../contracts/i_undo_policy.dart';

/// Disables undo completely (used by Hexa Lines and Hexa Sort).
final class NoUndoPolicy implements IUndoPolicy {
  const NoUndoPolicy();

  @override
  bool canUndo(int historyDepth) => false;

  @override
  int? get maxHistoryDepth => 0;
}

/// Allows undoing at most one move (used by Hexa Merge).
final class SingleStepUndoPolicy implements IUndoPolicy {
  const SingleStepUndoPolicy();

  @override
  bool canUndo(int historyDepth) => historyDepth > 0;

  @override
  int? get maxHistoryDepth => 1;
}

/// Allows unlimited undo/redo steps (used by Hexa Fit).
final class UnlimitedUndoPolicy implements IUndoPolicy {
  const UnlimitedUndoPolicy();

  @override
  bool canUndo(int historyDepth) => historyDepth > 0;

  @override
  int? get maxHistoryDepth => null;
}

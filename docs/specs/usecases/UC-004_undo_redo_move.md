# UC-004 — Undo / Redo Move & Match Retry

- **ID:** `UC-004`
- **Linked Requirements:** `FR-010`, `FR-021`, `FR-036`
- **Primary Entities:** `UndoMoveUseCase`, `RedoMoveUseCase`, `CommandHistory`, `MoveCommand`, `IUndoPolicy` (`NoUndoPolicy`, `SingleStepUndoPolicy`, `UnlimitedUndoPolicy`), `GameSnapshot`
- **Actor:** Player / `GameViewModel`

## Preconditions
- An active `StartedGame` exists with a `CommandHistory<TState>` configured with the variant's `IUndoPolicy`.

## Main Success Flow — Undo
1. The player triggers Undo (`GameViewModel.undo()`).
2. `UndoMoveUseCase.execute(NoParams())` invokes `CommandHistory.undo()`.
3. `CommandHistory` verifies `canUndo` (`policy.canUndo(_undoStack.length)`), pops the top `MoveCommand`, calls `command.undo()` (restoring the pre-move `GameSnapshot` onto `GameEngine`), and pushes it onto `_redoStack`.
4. `GameViewModel` publishes an updated `GameViewState` with refreshed `board`, `session`, `canUndo`, and `canRedo`.

## Main Success Flow — Redo
1. The player triggers Redo (`GameViewModel.redo()`).
2. `RedoMoveUseCase.execute(NoParams())` invokes `CommandHistory.redo()`.
3. `CommandHistory` verifies `canRedo` (`_redoStack.isNotEmpty`), pops the top `MoveCommand`, calls `command.redo()` (restoring the post-move `GameSnapshot` and returning the cached `MoveResult`), and pushes it back onto `_undoStack`.

## Alternative Flows
- **A1 (Retry Match — `FR-010`):** When a match ends (`won` or `lost`), `showGameEndDialog` allows the player to tap **Retry**, calling `GameViewModel.start()` (`UC-002`) to create a fresh session and history.
- **A2 (No-Undo Variant):** Under `NoUndoPolicy` (Hexa Lines, Hexa Sort), `maxHistoryDepth == 0` and `canUndo` is always `false`.
- **A3 (1-Step Undo Variant):** Under `SingleStepUndoPolicy` (Hexa Merge), `_undoStack` retains at most 1 command (`maxHistoryDepth == 1`).

## Error Handling
- **E1 (Undo Unavailable):** `CommandHistory.undo()` throws `StateError` if `!canUndo`.
- **E2 (Redo Unavailable):** `CommandHistory.redo()` throws `StateError` if `!canRedo`.

## Postconditions
- `GameEngine.board` and `GameEngine.session` match the exact pre-move (undo) or post-move (redo) snapshot without mutating the snapshot itself.

## Business Rules
- Executing any new accepted move clears `_redoStack`.
- Undo availability is governed exclusively by `IUndoPolicy` (never hardcoded by `gameId`).

## Verification Criteria
- `test/domain/commands/command_history_test.dart`, `test/application/use_cases_and_aop_test.dart`, `test/widget/app_ui_test.dart`.

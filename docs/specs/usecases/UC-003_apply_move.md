# UC-003 — Apply Player Move

- **ID:** `UC-003`
- **Linked Requirements:** `FR-005`, `FR-006`, `FR-007`, `FR-008`, `FR-009`, `FR-011`–`FR-016`, `FR-030`–`FR-035`, `NFR-001`, `NFR-004`
- **Primary Entities:** `ApplyMoveUseCase`, `CommandHistory`, `MoveCommand`, `GameEngine`, `GameSnapshot`, `IGameRules`, `IScoringPolicy`, `RuleResolution`, `MoveResult`, `GameEvent`
- **Actor:** Player / `GameViewModel`

## Preconditions
- An active `StartedGame` exists (`engine` + `history`).
- The player constructs a typed `TMove` (e.g., `PlacePieceMove(pieceId, target)` or `SlideMove(direction)`).

## Main Success Flow
1. `ApplyMoveUseCase.execute(move)` wraps `(engine, move)` in a `MoveCommand<TCell, TMove, TState>` and delegates to `CommandHistory.execute(command)`.
2. `MoveCommand.execute()` captures a pre-move `GameSnapshot` (`engine.snapshot()`) and calls `engine.processMove(move)`.
3. `GameEngine.processMove(move)` verifies `session.canMove` (`GameStatus.playing`) and `rules.isValid(board, move, session.state)`.
4. The engine clones `_board` (`workingBoard = _board.clone()`) and runs the atomic turn pipeline:
   - `appliedState = rules.apply(workingBoard, move, session.state)`
   - `resolution = rules.resolve(workingBoard, appliedState)`
   - `scoredState = scoringPolicy.applyScore(resolution.nextState, resolution)`
   - `nextStatus = rules.evaluateEnd(workingBoard, scoredState)`
5. If `nextStatus.isTerminal`, the session transitions to `won` or `lost` and appends `GameEventType.levelCompleted` or `GameEventType.gameOver`.
6. The engine commits `_board = workingBoard`, `_session = nextSession`, publishes all `GameEvent`s via `IGameEventPublisher`, and returns `MoveResult.accepted(...)`.
7. `MoveCommand` captures the post-move snapshot; `CommandHistory` clears `_redoStack` and pushes the command onto `_undoStack` respecting `IUndoPolicy.maxHistoryDepth`.

## Alternative Flows
- **A1 (Invalid Move or Non-Playing Session):** If `!session.canMove` or `!rules.isValid(...)`, `GameEngine` leaves `_board` and `_session` untouched, publishes `GameEventType.moveRejected`, and returns `MoveResult.rejected(...)`. `CommandHistory` does not push the command or clear `_redoStack`.

## Error Handling
- **E1 (Exception Mid-Turn):** Because rules mutate `workingBoard` (a clone), any thrown exception leaves `_board` and `_session` completely unchanged.

## Postconditions
- On accepted move: board, session state, score, and terminal status are updated atomically; observers (including `GameViewModel` audio feedback) receive all domain events.
- On rejected move: board and session state remain unchanged.

## Business Rules
- Every move MUST pass through `ApplyMoveUseCase -> CommandHistory -> MoveCommand -> GameEngine.processMove` so undo/redo stays consistent.
- `Hexa Lines` (`PlacePieceMove`) must validate that `pieceId` is in `LinesState.tray` and clear full lines across all 3 axes (`q`, `r`, `s`) simultaneously.
- `Hexa Merge` (`SlideMove`) must delegate 1D line collapsing to `TileMerger<MergeTile>` (each pair merges at most once per turn) and spawn a new `2`/`4` tile only when the board changed.

## Verification Criteria
- `test/domain/engine/game_engine_test.dart`, `test/domain/variants/hexa_lines/hexa_lines_test.dart`, `test/domain/variants/hexa_merge/hexa_merge_test.dart`, `test/application/use_cases_and_aop_test.dart`.

# UC-005 — Pause & Resume Game Session

- **ID:** `UC-005`
- **Linked Requirements:** `FR-051`
- **Primary Entities:** `PauseGameUseCase`, `ResumeGameUseCase`, `GameEngine`, `GameSession`, `GameStatus`, `GameViewModel`
- **Actor:** Player / App Lifecycle

## Preconditions
- An active `StartedGame` exists.

## Main Success Flow — Pause
1. The caller invokes `PauseGameUseCase.execute(NoParams())` (via `GameViewModel.pause()`).
2. `PauseGameUseCase` calls `engine.pause()`, transitioning `GameSession.status` from `GameStatus.playing` to `GameStatus.paused`.
3. The use case returns the updated `GameSession<TState>`.
4. `GameViewModel` publishes the updated `GameViewState`.

## Main Success Flow — Resume
1. The caller invokes `ResumeGameUseCase.execute(NoParams())` (via `GameViewModel.resume()`).
2. `ResumeGameUseCase` calls `engine.resume()`, transitioning `GameSession.status` from `GameStatus.paused` back to `GameStatus.playing`.
3. The use case returns the updated `GameSession<TState>`.
4. `GameViewModel` publishes the updated `GameViewState`.

## Alternative Flows
- **A1 (Move Attempt While Paused):** Any `ApplyMoveUseCase` call while `status == GameStatus.paused` is rejected by `GameEngine.processMove` (`MoveResult.rejected` + `GameEventType.moveRejected`).

## Error Handling
- **E1 (Pause When Not Playing):** Calling `PauseGameUseCase` when `status != GameStatus.playing` (already paused, won, or lost) throws `StateError`.
- **E2 (Resume When Not Paused):** Calling `ResumeGameUseCase` when `status != GameStatus.paused` throws `StateError`.

## Postconditions
- Session status accurately reflects `paused` or `playing` while preserving the underlying variant `state` and `HexBoard` untouched.

## Business Rules
- Terminal sessions (`won` / `lost`) can never be paused or resumed.

## Verification Criteria
- `test/domain/engine/game_session_test.dart`, `test/application/use_cases_gwt_test.dart` (`PauseGameUseCaseApiTest`, `ResumeGameUseCaseApiTest`), and `test/widget/app_ui_test.dart` (`HexaBlockAppUiApiTest`).

# UC-052 — Manage Local Player Progress

- **ID:** `UC-052`
- **Linked Requirements:** `FR-039`, `FR-040`, `FR-041`
- **Primary Entities:** `GetProgressUseCase`, `SaveProgressUseCase`, `PlayerProgress`, `IProgressRepository`
- **Actor:** Player / `GameViewModel`

## Preconditions
- An `IProgressRepository` implementation (e.g., `SharedPreferencesProgressAdapter`) is configured.

## Main Success Flow — Load Local Progress
1. `GameViewModel.start()` (or a level-selection screen) invokes `GetProgressUseCase.execute(gameId)`.
2. `GetProgressUseCase` validates `gameId.trim().isNotEmpty` and returns `IProgressRepository.findByGame(gameId)` (`PlayerProgress?`).

## Main Success Flow — Save Local Progress (Monotonic Merge)
1. After a score improvement, level completion, or match end, the caller invokes `SaveProgressUseCase.execute(incomingProgress)`.
2. `SaveProgressUseCase` validates `incomingProgress.gameId.trim().isNotEmpty` and reads `existing = await _repository.findByGame(incomingProgress.gameId)`.
3. If `existing != null`, the use case computes `merged = existing.merge(incomingProgress)` (monotonic merge: `max(bestScore)`, union of `completedLevels`, per-level `max(starsByLevel)`).
4. Otherwise, `merged = incomingProgress`.
5. The use case persists `merged` via `_repository.save(merged)`.

## Alternative Flows
- **A1 (First Match for Variant):** When `findByGame(gameId)` returns `null`, `GetProgressUseCase` returns `null` (defaulting UI `bestScore` to `0`) and `SaveProgressUseCase` persists `incomingProgress` directly.

## Error Handling
- **E1 (Blank `gameId`):** Throws `ArgumentError`.
- **E2 (Mismatched `gameId` on `PlayerProgress.merge`):** Throws `ArgumentError`.

## Postconditions
- Local progress for `gameId` never regresses: saving a lower score or single-level completion preserves prior `bestScore`, `completedLevels`, and higher per-level star counts.

## Business Rules
- `GameViewModel` MUST read local progress through `GetProgressUseCase` (decorated via `UseCaseDecorator`) rather than calling `IProgressRepository` directly.
- Monotonic merge semantics in `PlayerProgress.merge` mirror `hexablock-backend`'s `ProgressRecord.merge`.

## Verification Criteria
- `test/application/use_cases_and_aop_test.dart` & `test/application/use_cases_gwt_test.dart` (`GetProgressUseCaseApiTest`, `SaveProgressUseCaseApiTest`).

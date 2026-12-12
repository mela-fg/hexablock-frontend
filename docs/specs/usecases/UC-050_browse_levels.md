# UC-050 — Browse & Load Levels

- **ID:** `UC-050`
- **Linked Requirements:** `FR-017`, `FR-037`, `FR-039`, `NFR-008`
- **Primary Entities:** `ListLevelsUseCase<TPiece>`, `GetLevelUseCase<TPiece>`, `LevelQuery`, `ILevelRepository<TPiece>`, `LevelDefinition<TPiece>`
- **Actor:** Player / Level Selection UI

## Preconditions
- An `ILevelRepository<TPiece>` implementation (local JSON assets or remote `LevelApiAdapter`) is provided for the target variant (`hexa-fit` or `hexa-sort`).

## Main Success Flow — List Levels
1. The caller invokes `ListLevelsUseCase<TPiece>.execute(gameId)`.
2. The use case validates that `gameId.trim().isNotEmpty`.
3. The use case calls `ILevelRepository<TPiece>.listByGame(gameId)` and returns `List<LevelDefinition<TPiece>>`.

## Main Success Flow — Load Single Level
1. The caller invokes `GetLevelUseCase<TPiece>.execute(LevelQuery(gameId, levelId))`.
2. The use case validates non-blank `gameId` and `levelId`.
3. The use case calls `ILevelRepository<TPiece>.get(gameId, levelId)` and returns `LevelDefinition<TPiece>`.

## Alternative Flows
- **A1 (Empty Catalog):** If no levels exist yet for `gameId`, `ListLevelsUseCase` returns an empty list `[]`.

## Error Handling
- **E1 (Blank Identifier):** Blank `gameId` (or blank `levelId` in `GetLevelUseCase`) throws `ArgumentError`.
- **E2 (Missing Level):** Repository/adapter failure propagates upward for AOP error logging and UI retry handling.

## Postconditions
- Typed `LevelDefinition<TPiece>` objects are returned without coupling Layer 2 to JSON parsing or HTTP transport.

## Business Rules
- Level definitions are strictly scoped by `gameId` and parameterized by `TPiece` (`PolyHexPiece` for Hexa Fit, `ColorStack` for Hexa Sort).

## Verification Criteria
- `test/application/remote_use_cases_test.dart` & `test/application/use_cases_gwt_test.dart` (`ListLevelsUseCaseApiTest`).

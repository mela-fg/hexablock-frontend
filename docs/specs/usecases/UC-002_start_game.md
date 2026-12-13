# UC-002 — Start Game Session

- **ID:** `UC-002`
- **Linked Requirements:** `FR-003`, `FR-004`, `FR-017`, `NFR-001`, `NFR-005`, `C-006`, `C-007`
- **Primary Entities:** `StartGameUseCase`, `StartGameRequest`, `StartedGame`, `IGameFactory`, `HexBoard<TCell>`, `GameEngine`, `CommandHistory`, `GameEventBus`, `SeededRandom`
- **Actor:** Player / `GameViewModel`

## Preconditions
- A concrete `IGameFactory<TCell, TMove, TState, TPiece>` is provided for the target `gameId`.
- If `StartGameRequest.levelId` is non-null, an `ILevelRepository<TPiece>` must be injected.

## Main Success Flow
1. The caller invokes `StartGameUseCase.execute(StartGameRequest(gameId, levelId?, seed?))`.
2. If `request.levelId != null`, the use case loads `LevelDefinition<TPiece>` from `ILevelRepository<TPiece>.get(gameId, levelId)`.
3. The use case resolves `effectiveRng = request.seed != null ? SeededRandom(request.seed!) : _rng`.
4. The use case asks `IGameFactory` to assemble a coherent per-session family:
   - `createBoard(level: level, rng: effectiveRng)`
   - `createPieceSource(level: level, rng: effectiveRng)`
   - `createRules(pieceSource)`
   - `createScoringPolicy()`
   - `createProgressModel()`
   - `createUndoPolicy()`
   - `createInitialState(level: level, source: pieceSource)`
5. The use case creates a fresh `IGameEventPublisher` (defaulting to `GameEventBus`), a fresh `GameEngine<TCell, TMove, TState>`, and a fresh `CommandHistory<TState>(policy: undoPolicy)`.
6. The use case returns `StartedGame<TCell, TMove, TState>(engine, history, progressModel, eventPublisher)`.

## Alternative Flows
- **A1 (Endless Variant):** When `request.levelId == null` (e.g., `hexa-lines`, `hexa-merge`), `ILevelRepository` is not queried and the factory builds its default hexagonal `BoardShape`.
- **A2 (Unseeded Play):** When both `request.seed` and injected `_rng` are `null`, the factory's piece source creates a default timestamp-seeded PRNG.

## Error Handling
- **E1 (Missing Level Repository):** If `request.levelId != null` and `_levels == null`, throw `StateError('An ILevelRepository is required when levelId is provided.')`.

## Postconditions
- A brand-new, isolated `GameEngine` (never Singleton) is in `GameStatus.playing` with an empty `CommandHistory`.
- For seeded games (including `hexa-merge` initial tile placement and `hexa-lines` initial 3-piece tray), identical seeds produce identical starting boards and trays.

## Business Rules
- `effectiveRng` must be passed to **both** `createBoard` and `createPieceSource` so variants that spawn initial board tiles (e.g., Hexa Merge) are 100% deterministic under `StartGameRequest.seed` (`NFR-005`).
- `createInitialState` receives the created `pieceSource` so initial trays consume from the exact same seeded stream as subsequent turns.

## Verification Criteria
- `test/application/use_cases_and_aop_test.dart` & `test/application/use_cases_gwt_test.dart`: Starting Hexa Merge with the same `StartGameRequest.seed` produces identical initial boards; missing `ILevelRepository` with `levelId` throws `StateError`.

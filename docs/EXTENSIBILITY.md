# HexaBlock Suite — Engine Extensibility Guide

This guide explains how **HexaBlock Suite** implements **four distinct games on a single generic engine** (`GameEngine<TCell, TMove, TState>`) and demonstrates, step by step, how to add a **fifth variant (e.g., Hexa Fill)** without modifying the shared engine.

> **Current Implementation Status (2026-12-14):**
> - **Implemented:** `HexCoord`, `HexGeometry`, `HexAxis`, `HexDirection`, `BoardShape`, `Cell<TCell>`, `HexBoard<TCell>` (with `clone()`), `GameStatus`, `GameSession<TState extends Object>`, `GameSnapshot`, `GameEngine<TCell, TMove, TState>`, `IGameRules`, `IGameFactory`, `IPieceSource`, `IScoringPolicy`, `IProgressModel`, `IUndoPolicy`, `IMergeable<T>`, `ITimed`, `ILevelBuilder`/`LevelBuilder<TPiece>`, `CommandHistory`, `GameEventBus`, `SeededRandom`, Layer 2 use cases/ports, `TracingUseCaseDecorator` (AOP), `GameViewModel`, `HexBoardWidget<TCell>`, all four variants (**Hexa Lines**, **Hexa Fit** with 15 levels, **Hexa Sort** with 12 levels, and **Hexa Merge**), remote HTTP adapters (`LevelApiAdapter`, `ProgressSyncApiAdapter`, `AuthApiAdapter`, `LeaderboardApiAdapter`), `AudioPlayerAdapter` + `AudioPlayersDriver`, and automated Android APK release packaging (`.github/workflows/release-apk.yml`).

![Extensibility Diagram](uml/rendered/06_extensibilidad.svg)

---

## 1. Core Architecture: Closed for Modification (OCP)

Because all variant-specific data types (`TCell`, `TMove`, `TState`, `TPiece`) are abstracted behind generic parameters and interfaces, adding a new game variant **never modifies** any file in the core engine or application use cases:

| File / Component | Layer | Modified when adding a 5th variant? |
|---|---|---|
| `lib/domain/geometry/` (`HexCoord`, `HexGeometry`, `HexAxis`, `HexDirection`, `BoardShape`) | Layer 1 (Domain) | **No** |
| `lib/domain/board/` (`Cell<TCell>`, `HexBoard<TCell>`) | Layer 1 (Domain) | **No** |
| `lib/domain/engine/` (`GameStatus`, `GameSession<TState>`, `GameEngine<TCell, TMove, TState>`, `GameSnapshot`, `MoveResult`, `RuleResolution`) | Layer 1 (Domain) | **No** |
| `lib/domain/contracts/` (`IGameRules`, `IGameFactory`, `IScoringPolicy`, `IPieceSource`, `IProgressModel`, `IUndoPolicy`, `IRandomSeeded`, `ITimed`) | Layer 1 (Domain) | **No** |
| `lib/domain/commands/` & `lib/domain/events/` (`CommandHistory`, `MoveCommand`, `IGameEventPublisher`) | Layer 1 (Domain) | **No** |
| `lib/application/` (`StartGameUseCase`, `ApplyMoveUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `SaveProgressUseCase`, `SyncProgressUseCase`, `GetLeaderboardUseCase`, `GetLevelUseCase`) | Layer 2 (Application) | **No** |
| `lib/presentation/viewmodels/` (`GameViewModel`) & `lib/infrastructure/` (`TracingUseCaseDecorator`, `SharedPreferencesProgressAdapter`, `LevelApiAdapter`) | Layer 3–4 | **No** (except registering the new factory in the composition root `lib/config/`) |

---

## 2. Extension Points Overview

Every variant provides an **Abstract Factory** (`IGameFactory<TCell, TMove, TState, TPiece>`) that supplies a coherent family of strategies and policies to `GameEngine` and `CommandHistory`:

| Extension Point | Responsibility |
|---|---|
| `TCell` | Type stored inside `HexBoard<TCell>` (e.g. `HexColor`, `PieceId`, `ColorStack`, `MergeTile`) |
| `TMove` | Typed player action (e.g. `PlacePieceMove`, `FitMove`, `PlaceStackMove`, `SlideMove`) |
| `TState extends Object` | Immutable variant state wrapped by `GameSession<TState>` |
| `TPiece` | Piece/tile unit produced by `IPieceSource<TPiece>` |
| `IGameRules<TCell, TMove, TState>` | `isValid()`, `apply()`, `resolve()`, `evaluateEnd()` |
| `IScoringPolicy<TState>` | Computes score/star updates from `RuleResolution<TState>` |
| `IPieceSource<TPiece>` | Supplies next batch/tray from RNG (`IRandomSeeded`) or fixed level list |
| `IProgressModel<TState>` | Maps terminal session state to `PlayerProgress` (high score vs. level stars) |
| `IUndoPolicy` | Governs `CommandHistory` (`NoUndoPolicy`, `SingleStepUndoPolicy`, `UnlimitedUndoPolicy`) |
| `IGameFactory<TCell, TMove, TState, TPiece>` | Instantiates board shape, piece source, rules, scoring, progress, undo policy, and initial state |

---

## 3. Step-by-Step: Adding a 5th Variant (`Hexa Fill`)

Suppose we add **Hexa Fill** (a puzzle where the player paints all empty cells of an arbitrary hexagonal shape by sliding along axes without lifting, supporting unlimited undo/redo).

### Step 1 — Create Variant Models (`lib/domain/variants/hexa_fill/`)
Create the variant-specific types without touching `HexBoard<TCell>` or `GameEngine`:
1. `fill_color.dart`: Define `FillColor` (`TCell` candidate) or reuse `HexColor`.
2. `paint_cell_move.dart`: Define `PaintCellMove` (`target: HexCoord`, `color: FillColor`).
3. `fill_state.dart`: Define immutable `FillState` (`levelId`, `moveCount`, `elapsedSeconds`, `cursorPosition`) implementing `ITimed`.

### Step 2 — Implement Strategy Contracts (`lib/domain/variants/hexa_fill/`)
4. `fill_rules.dart`: Implement `IGameRules<FillColor, PaintCellMove, FillState>`:
   - `isValid`: checks `board.contains(move.target)` and adjacency/empty-cell rules using `HexGeometry.neighbors`.
   - `apply`: places `FillColor` via `board.setContent(...)` and returns updated `FillState`.
   - `resolve`: emits `GameEvent`s if a region is completed.
   - `evaluateEnd`: returns `GameStatus.won` when all shape coordinates are painted, or `GameStatus.lost` if deadlocked.
5. `fill_scoring_policy.dart`: Implement `IScoringPolicy<FillState>`.
6. `fill_progress_model.dart`: Implement `IProgressModel<FillState>` (stars based on moves and `elapsedSeconds`).

### Step 3 — Implement Abstract Factory (`lib/domain/variants/hexa_fill/`)
7. `fill_factory.dart`: Implement `IGameFactory<FillColor, PaintCellMove, FillState, FillColor>`:
   - `createBoard(level)` returns `HexBoard<FillColor>.empty(level.shape)`.
   - `createRules(source)` returns `FillRules`.
   - `createScoringPolicy()` returns `FillScoringPolicy`.
   - `createProgressModel()` returns `FillProgressModel`.
   - `createUndoPolicy()` returns `UnlimitedUndoPolicy`.
   - `createInitialState(level)` returns initial `FillState`.

### Step 4 — Wire Configuration Only (`lib/config/` & Backend Level Schema)
8. Register `'hexa-fill': FillFactory()` in the factory registry inside `lib/config/providers.dart` and add the menu entry + localized strings (`en` / `es`).
9. Seed level JSONs internally via `UpsertLevelUseCase` / `pnpm seed:levels` from `prisma/seed_levels_catalog.json` with `gameId: "hexa-fill"` (note: per `UC-B06`, `POST /levels` is intentionally unexposed over public HTTP). **No backend schema migration or engine code edit is needed.**

### Step 5 — Add Isolated Unit Tests (`test/domain/variants/hexa_fill/`)
10. Add `fill_rules_test.dart` following `should_[expected_result]_when_[condition]`, **Given-When-Then**, `[SUT]ApiTest`, and **Object Mother**.

---

## 4. Handling Small Defense Variations (No Engine Changes)

| Requested Variation | Where it is implemented | Engine / Use Case modified? |
|---|---|---|
| **New board size or custom shape** (e.g., radius 5 or ring shape) | Pass a new `BoardShape` (via `BoardShape.hexagon(5)` or custom coordinate set / JSON `LevelDefinition`) to `HexBoard.empty(shape)` in the variant's `IGameFactory.createBoard`. | **No** |
| **New scoring formula** (e.g., time bonus or streak multiplier) | Create a new `IScoringPolicy<TState>` class and return it from `IGameFactory.createScoringPolicy()`. | **No** |
| **New poly-hex piece shape** | Add coordinate offsets in piece catalog or JSON level config read by `LevelBuilder<TPiece>` / `IPieceSource<TPiece>`. | **No** |
| **Enable/disable Undo for a variant** | Swap `createUndoPolicy()` between `NoUndoPolicy`, `SingleStepUndoPolicy`, and `UnlimitedUndoPolicy`. | **No** |
| **Add logging/caching/auth cross-cutting behavior** | Wrap `IUseCase<TReq, TRes>` with a new `IUseCase` decorator in `lib/config/`. | **No** |

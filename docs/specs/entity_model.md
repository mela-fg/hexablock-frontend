# Entity Model & Domain Glossary — HexaBlock Suite (Frontend Client)

> **Scope:** Conceptual domain model and ubiquitous vocabulary for `hexablock-frontend` (`lib/domain/`).
> **Companion Specs:** [requirements_catalog.md](requirements_catalog.md) · Detailed class-level UML in [../uml/00_dominio_unificado.mmd](../uml/00_dominio_unificado.mmd) (`01`–`03`).
> **Rule:** Every term, type parameter, and `gameId` slug below is canonical. Humans and AI agents must use these exact names in specs, code, tests, and commits.

---

## 1. Conceptual Domain Diagram

```mermaid
classDiagram
direction TB

class BoardShape {
  +coordinates : Set~HexCoord~
  +size : int
}

class HexBoard~TCell~ {
  +shape : BoardShape
  +cellCount : int
}

class Cell~TCell~ {
  +position : HexCoord
  +content : TCell?
}

class GameSession~TState extends Object~ {
  +state : TState
  +status : GameStatus
}

class GameEngine~TCell, TMove, TState extends Object~ {
  +board : HexBoard~TCell~
  +session : GameSession~TState~
}

class GameSnapshot~TCell, TState extends Object~ {
  +board : HexBoard~TCell~
  +session : GameSession~TState~
  +timestamp : DateTime
}

class CommandHistory~TState extends Object~ {
  +canUndo : bool
  +canRedo : bool
}

class GameEvent {
  +type : GameEventType
  +timestamp : DateTime
  +details : Map~String, Object~
}

class PlayerProgress {
  +gameId : String
  +bestScore : int
  +completedLevels : Set~String~
  +starsByLevel : Map~String, int~
}

class LevelDefinition~TPiece~ {
  +gameId : String
  +levelId : String
  +shape : BoardShape
  +pieces : List~TPiece~
  +goals : Map~String, Object~
}

class IGameFactory~TCell, TMove, TState, TPiece~ {
  <<Abstract Factory>>
}

class IGameRules~TCell, TMove, TState~ {
  <<Strategy>>
}

class IUndoPolicy {
  <<Strategy>>
}

class IMergeable~T~ {
  <<Scoped Bounded Generic>>
}

BoardShape "1" *-- "1..*" HexCoord : defines
HexBoard "1" *-- "1..*" Cell : holds
HexBoard --> BoardShape : shaped by
Cell --> HexCoord : positioned at
GameEngine --> HexBoard : mutates atomically
GameEngine --> GameSession : advances
GameEngine --> IGameRules : validates & resolves
GameEngine ..> GameSnapshot : captures / restores
GameEngine ..> GameEvent : emits
CommandHistory --> IUndoPolicy : governed by
CommandHistory ..> GameEngine : replays via MoveCommand
IGameFactory ..> HexBoard : creates
IGameFactory ..> IGameRules : creates
IGameFactory ..> IUndoPolicy : creates
IGameFactory ..> LevelDefinition : configured by
GameSession ..> PlayerProgress : evaluated into
```

---

## 2. Canonical Variant Binding Table

All four games share the exact same `HexBoard<TCell>`, `GameSession<TState>`, `GameEngine<TCell, TMove, TState>`, and `CommandHistory<TState>`:

| Variant | Canonical `gameId` | `TCell` | `TMove` | `TState` | `TPiece` | Board Shape (`C-006`) | Undo Policy | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Hexa Lines** | `hexa-lines` | `HexColor` | `PlacePieceMove` | `LinesState` | `PolyHexPiece` | Hexagon radius 4 (61 cells) | `NoUndoPolicy` | Implemented |
| **Hexa Fit** | `hexa-fit` | `PieceId` | `FitMove` | `FitState` (`ITimed`) | `PolyHexPiece` | Arbitrary closed `BoardShape` per level | `UnlimitedUndoPolicy` | Implemented |
| **Hexa Sort** | `hexa-sort` | `ColorStack` | `PlaceStackMove` | `SortState` | `ColorStack` | Hexagon radius 2 (19 cells) | `NoUndoPolicy` | Implemented |
| **Hexa Merge** | `hexa-merge` | `MergeTile` (`IMergeable`) | `SlideMove` | `MergeState` | `MergeTile` | Hexagon radius 2 (19 cells) | `SingleStepUndoPolicy` | Implemented |

---

## 3. Shared Domain Glossary

### 3.1 Geometry & Board (`lib/domain/geometry/`, `lib/domain/board/`)

| Entity / Concept | Status | Linked FR / C | Definition & Invariants |
| :--- | :--- | :--- | :--- |
| **`HexCoord`** | Implemented | `FR-004`, `C-006` | Immutable axial coordinate `(q, r)` with derived cube coordinate `s = -q - r` (`q + r + s == 0`). Supports vector addition (`operator+`) and value equality. |
| **`HexAxis`** | Implemented | `FR-013`, `C-006` | Enum `{q, r, s}` identifying the three parallel line families on a hex grid. |
| **`HexDirection`** | Implemented | `FR-030`, `C-006` | Enum `{e, se, sw, w, nw, ne}` ordered clockwise for pointy-top axial hex neighbors. |
| **`HexGeometry`** | Implemented | `FR-004`, `FR-013`, `FR-019` | Pure-Dart static math utility (`step`, `neighbors`, `distance`, `rotate` by 60° steps, `axisLine`). Zero game rules or Flutter imports. |
| **`BoardShape`** | Implemented | `FR-004`, `FR-017`, `C-006` | Unmodifiable `Set<HexCoord>` defining which cells exist on a board (`BoardShape.hexagon(radius)` or arbitrary closed set). |
| **`Cell<TCell>`** | Implemented | `FR-004`, `NFR-001` | Immutable cell wrapper pairing `position: HexCoord` with nullable `content: TCell?` (`isEmpty => content == null`). |
| **`HexBoard<TCell>`** | Implemented | `FR-004`, `FR-006`, `NFR-001` | Generic mutable board storing `Map<HexCoord, Cell<TCell>>` constrained to `shape`. Supports `clone()` for atomic turn rollback and snapshots. |

### 3.2 Engine, Session, Snapshots & Progress (`lib/domain/engine/`, `lib/domain/levels/`)

| Entity / Concept | Status | Linked FR / C | Definition & Invariants |
| :--- | :--- | :--- | :--- |
| **`GameStatus`** | Implemented | `FR-008`, `FR-051` | Enum `{playing, paused, won, lost}` with `isTerminal => won \|\| lost`. |
| **`GameSession<TState extends Object>`** | Implemented | `FR-003`, `FR-008`, `FR-051`, `C-008` | Immutable lifecycle state machine wrapping non-nullable variant `state` and `status`. Transitions: `start`, `updateState`, `pause`, `resume`, `finish`. |
| **`GameEngine<TCell, TMove, TState>`** | Implemented | `FR-003`–`FR-009`, `FR-051`, `C-007` | Per-session turn orchestrator (never Singleton). `processMove` clones the board, runs `isValid -> apply -> resolve -> applyScore -> evaluateEnd`, updates state atomically, and publishes `GameEvent`s. |
| **`GameSnapshot<TCell, TState>`** | Implemented | `FR-006`, `FR-021`, `FR-036` | Immutable point-in-time capture (`GameSnapshot.capture`) holding a cloned `HexBoard<TCell>`, `GameSession<TState>`, and UTC `timestamp`. |
| **`RuleResolution<TState>`** | Implemented | `FR-007`, `FR-009` | Output of `IGameRules.resolve`: `nextState`, unmodifiable `events`, and `clearedCount`. |
| **`MoveResult<TState>`** | Implemented | `FR-005`, `FR-006` | Outcome returned by `GameEngine.processMove` / `MoveCommand` (`MoveResult.accepted` or `MoveResult.rejected` with `errorMessage` and `events`). |
| **`PlayerProgress`** | Implemented | `FR-039`–`FR-041`, `FR-044` | Variant-agnostic progress summary (`gameId`, `bestScore`, unmodifiable `completedLevels`, unmodifiable `starsByLevel`). |
| **`LevelDefinition<TPiece>`** | Implemented | `FR-017`, `FR-024`, `NFR-008` | Generic level blueprint (`gameId`, `levelId`, `shape`, `pieces`, `goals: Map<String, Object>`). |
| **`SeededRandom`** | Implemented | `FR-011`, `FR-032`, `NFR-005` | Deterministic PRNG implementing `IRandomSeeded` backed by `dart:math.Random(seed)`. |

### 3.3 Domain Contracts (`lib/domain/contracts/`)

| Contract | Status | Pattern / Role | Responsibility |
| :--- | :--- | :--- | :--- |
| **`IGameRules<TCell, TMove, TState>`** | Implemented | Strategy | Encapsulates `isValid`, `apply`, `resolve`, and `evaluateEnd` for a variant. |
| **`IGameFactory<TCell, TMove, TState, TPiece>`** | Implemented | Abstract Factory | Creates a coherent family: board, piece source, rules, scoring policy, progress model, undo policy, and initial state (`createInitialState({level, source})`). |
| **`IPieceSource<TPiece>`** | Implemented | Strategy | Supplies piece/stack/tile batches (`nextBatch()`, `hasRemaining()`). |
| **`IScoringPolicy<TState>`** | Implemented | Strategy | Pure score computation (`applyScore(state, resolution)`). |
| **`IProgressModel<TState>`** | Implemented | Strategy | Maps `GameSession<TState>` into persistent `PlayerProgress`. |
| **`IUndoPolicy`** | Implemented | Strategy | Controls undo depth (`canUndo(historyDepth)`, `maxHistoryDepth`). |
| **`IRandomSeeded`** | Implemented | Injectable Service | Seeded RNG interface (`seed`, `nextInt(max)`, `nextDouble()`). |
| **`IMergeable<T>`** | Implemented | Scoped Bounded Generic (`C-008`) | `canMergeWith(other)` and `mergeWith(other)`. Scoped strictly to `MergeTile` and `TileMerger`. |
| **`ITimed`** | Implemented | ISP Capability | Exposes `elapsedSeconds` on timed variant states (e.g., `FitState`). |
| **`ILevelBuilder<TPiece>` / `LevelBuilder<TPiece>`** | Implemented | Builder | Step-by-step construction of `LevelDefinition<TPiece>` (`setGameId`, `setLevelId`, `setShape`, `setPieces`, `setGoals`, `build`). |

### 3.4 Events & Command History (`lib/domain/events/`, `lib/domain/commands/`)

| Entity / Concept | Status | Linked FR | Definition & Invariants |
| :--- | :--- | :--- | :--- |
| **`GameEventType`** | Implemented | `FR-007`, `FR-008`, `FR-042` | Enum `{lineCleared, stackMerged, tileMerged, levelCompleted, gameOver, moveRejected}`. |
| **`GameEvent`** | Implemented | `FR-007`, `FR-042` | Immutable domain event (`type`, UTC `timestamp`, unmodifiable `details: Map<String, Object>`). |
| **`IGameEventPublisher` / `IGameEventListener` / `GameEventBus`** | Implemented | `FR-042` | Synchronous in-memory Observer bus in Layer 1 decoupling `GameEngine` from UI/audio (`GameViewModel` implements `IGameEventListener`). |
| **`IGameCommand<TState>` / `MoveCommand<TCell, TMove, TState>`** | Implemented | `FR-021`, `FR-036` | Command wrapping a single move with `_before`/`_after` `GameSnapshot`s and cached `_result` for deterministic `undo()`/`redo()`. |
| **`CommandHistory<TState>`** | Implemented | `FR-021`, `FR-036` | Manages `_undoStack` and `_redoStack` under an `IUndoPolicy` (`NoUndoPolicy`, `SingleStepUndoPolicy`, `UnlimitedUndoPolicy`); exposes `canUndo`, `canRedo`, `undoDepth`, `redoDepth`. |

### 3.5 Shared Pieces & Variant Entities (`lib/domain/pieces/`, `lib/domain/variants/`)

| Entity / Concept | Status | Variant(s) | Definition & Invariants |
| :--- | :--- | :--- | :--- |
| **`HexColor`** | Implemented | Lines, Fit, Sort | Enum `{red, blue, green, amber, purple, teal}`. |
| **`PieceId`** | Implemented | Lines, Fit | Immutable typed string identifier for poly-hex pieces. |
| **`PolyHexPiece`** | Implemented | Lines, Fit | Composite/Prototype piece (`id`, non-empty `offsets: List<HexCoord>`, `color`, `cellCount`, `occupiedCoords(origin)`, `rotate(clockwiseSteps)`). |
| **`PlacePieceMove` / `LinesState`** | Implemented | Hexa Lines | `PlacePieceMove(pieceId, target)` references a tray piece by `PieceId` (never raw `PolyHexPiece`). `LinesState` holds `score`, `combo`, `streak`, `lastPlacedCells`, and unmodifiable `tray`. |
| **`LinesPieceCatalog` / `LinesPieceSource` / `LinesScoringPolicy` / `LinesProgressModel`** | Implemented | Hexa Lines | 16 poly-hex templates (1–5 cells), seeded 3-piece tray source, placement + quadratic combo + streak scoring, high-score progress mapper. |
| **`MergeTile` / `TileMerger<TCell extends IMergeable<TCell>>` / `LineMergeOutcome<TCell>`** | Implemented | Hexa Merge | Power-of-two tile (`value >= 2`) implementing `IMergeable<MergeTile>`, plus bounded-generic single-pass line merger used by `MergeRules`. |
| **`SlideMove` / `MergeState` / `MergePieceSource` / `MergeScoringPolicy` / `MergeProgressModel`** | Implemented | Hexa Merge | 6-direction slide payload, state (`score`, `targetValue`, `seed`, `lastMergePoints`, `lastMergedValues`), seeded 90%/10% `2`/`4` spawner, merge-sum scoring, high-score progress mapper. |
| **`FitMoveAction` / `FitMove` / `FitState` / `FitRules` / `FitFactory`** | Implemented | Hexa Fit | Exact-fit level placement/removal/60°-rotation model with `ITimed` elapsed seconds, 1–3 star scoring (`FitScoringPolicy`), 15-level catalog + JSON codec (`FitLevelCatalog`), progress mapping (`FitProgressModel`), and unlimited undo. |
| **`ColorStack` / `PlaceStackMove` / `SortState` / `SortRules` / `SortFactory`** | Implemented | Hexa Sort | Layered color stack model (`layers`, `topColor`, `topCount`, `length`), adjacent highest-count cascade transfers, 10-tile clear rule (`GameEventType.stackMerged`), 12-level catalog + JSON codec (`SortLevelCatalog`), star/goal scoring (`SortScoringPolicy`), progress mapping (`SortProgressModel`), and `NoUndoPolicy`. |

---

### 3.6 Authentication Contracts

- `AuthCredentials` contains email and password for login.
- `RegistrationCredentials` adds a required username. The client validates ASCII characters and length after trimming, then lowercases the value before submission.
- `AuthSession` holds the server UUID, email, username, and access token. Older local sessions can omit username and still authenticate by their existing token. Home and the account card display username when available and a localized Account label for a legacy session.

- `LeaderboardEntry` keeps `userId` for internal identity and uses the public `username` for display.

## 4. Vocabulary Guardrails (Do Not Confuse)

- **`StartedGame` vs. `StartedSession`:** The Layer 2 return bundle of `StartGameUseCase` is **`StartedGame<TCell, TMove, TState>`** (never `StartedSession`).
- **`IUndoPolicy` vs. `IUndoable`:** Undo capability is governed exclusively by **`IUndoPolicy`** (`NoUndoPolicy`, `SingleStepUndoPolicy`, `UnlimitedUndoPolicy`). `IUndoable` has been removed from the project.
- **`PlacePieceMove.pieceId`:** Always pass `PieceId` (looked up in `LinesState.tray`), never a full `PolyHexPiece`.
- **`UseCaseDecorator`:** Layer 3 (`GameViewModel`) wraps use cases via the Layer 2 `UseCaseDecorator` typedef injected from `lib/config/providers.dart`; `lib/presentation/` must never import `lib/infrastructure/`.

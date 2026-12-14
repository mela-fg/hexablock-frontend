# Requirements Catalog — HexaBlock Suite (Frontend Client)

> **Scope:** Flutter mobile client & shared generic puzzle engine (`hexablock-frontend`).
> **Companion Catalog:** Exclusive REST API & server requirements (`FR-045`–`FR-050`, `FR-052`, `NFR-010`) live in `hexablock-backend/docs/specs/requirements_catalog.md`.
> **SSOT Traceability Convention:** `FR-###` / `NFR-###` / `C-###` → `docs/specs/usecases/UC-###.md` → `docs/specs/entity_model.md` & `docs/uml/*.mmd` → `lib/` → `test/`.

---

## 1. Functional Requirements (FR)

### 1.1 General System & Core Engine

| ID | Category | Requirement Description | Priority | Status | Traceability (UC / Code) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **FR-001** | Core / UI | The system shall display a main screen that allows access to all four game variants. | Mandatory | Implemented | `UC-001` · `HomeScreen` |
| **FR-002** | Core / UI | The system shall allow the user to select a game variant. | Mandatory | Implemented | `UC-001` · `HomeScreen`, `SelectVariantUseCase` |
| **FR-003** | Core | The system shall allow starting a game session according to the selected variant. | Mandatory | Implemented | `UC-002` · `StartGameUseCase`, `IGameFactory` |
| **FR-004** | Core / Board | The system shall generate and render a hexagonal board conforming to the configuration of each variant. | Mandatory | Implemented | `UC-002` · `BoardShape`, `HexBoard<TCell>`, `HexBoardWidget<TCell>` |
| **FR-005** | Core / Input | The system shall receive and validate moves performed by the player. | Mandatory | Implemented | `UC-003` · `GameViewModel.submitMove`, `ApplyMoveUseCase`, `IGameRules.isValid` |
| **FR-006** | Core / State | The system shall update the board state after each valid move atomically (leaving no partial mutations on invalid/failed moves). | Mandatory | Implemented | `UC-003` · `GameEngine.processMove`, `GameSnapshot`, `HexBoard.clone` |
| **FR-007** | Core / Rules | The system shall apply the specific resolution rules of each variant. | Mandatory | Implemented | `UC-003` · `IGameRules.resolve`, `RuleResolution` |
| **FR-008** | Core / Rules | The system shall determine the victory or defeat conditions corresponding to the game variant. | Mandatory | Implemented | `UC-003` · `IGameRules.evaluateEnd`, `GameSession.finish`, `GameStatus` |
| **FR-009** | Core / Scoring | The system shall calculate and display the score according to the variant's rules. | Mandatory | Implemented | `UC-003` · `IScoringPolicy`, `GameHudChip` |
| **FR-010** | Core / UI | The system shall display the match results and allow retrying or continuing when applicable. | Mandatory | Implemented | `UC-004` · `showGameEndDialog`, `HexaFitScreen`, `HexaSortScreen`, `GameViewModel.start` |
| **FR-051** | Core / Lifecycle | The system shall support pausing and resuming an active game session while blocking moves in non-playing states. | Mandatory | Implemented | `UC-005` · `GameSession.pause/resume`, `GameEngine.pause/resume`, `GamePauseOverlay`, all 4 game screens |

### 1.2 Variant A — Hexa Lines (Endless Mode)

| ID | Category | Requirement Description | Priority | Status | Traceability (UC / Code) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **FR-011** | Hexa Lines | The system shall offer three pieces of 1 to 5 cells in a tray. | Mandatory | Implemented | `UC-010` · `LinesPieceCatalog`, `LinesPieceSource`, `LinesState` |
| **FR-012** | Hexa Lines | The player shall be able to place a piece (via drag-and-drop with live ghost preview or tap) only when it fits completely into free cells. | Mandatory | Implemented | `UC-010` · `LinesRules`, `PlacePieceMove`, `HexGhostPreview`, `HexaLinesScreen` |
| **FR-013** | Hexa Lines | The system shall identify and clear complete lines across any of the three hexagonal axes (`q`, `r`, `s`). | Mandatory | Implemented | `UC-010` · `LinesRules.resolve`, `HexBoard.getAxisLine` |
| **FR-014** | Hexa Lines | The system shall calculate points for piece placement, cleared lines, combos, and streaks. | Mandatory | Implemented | `UC-010` · `LinesScoringPolicy` |
| **FR-015** | Hexa Lines | The system shall generate a new tray once all three pieces have been consumed. | Mandatory | Implemented | `UC-010` · `LinesRules.apply`, `LinesPieceSource` |
| **FR-016** | Hexa Lines | The system shall end the match when none of the available pieces can be placed on the board. | Mandatory | Implemented | `UC-010` · `LinesRules.evaluateEnd` |

### 1.3 Variant B — Hexa Fit (Exact-Fit Levels)

| ID | Category | Requirement Description | Priority | Status | Traceability (UC / Code) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **FR-017** | Hexa Fit | The system shall load the closed board shape and the fixed set of pieces defined for each level. | Mandatory | Implemented | `UC-002`, `UC-050` · `LevelDefinition`, `LevelBuilder`, `FitLevelCatalog`, `FitFactory`, `LocalFitLevelRepository` |
| **FR-018** | Hexa Fit | The player shall be able to place pieces without leaving gaps outside the target shape or overlapping pieces. | Mandatory | Implemented | `UC-003` · `FitRules`, `FitMove`, `HexaFitScreen` |
| **FR-019** | Hexa Fit | The player shall be able to rotate pieces in multiples of 60°. | Mandatory | Implemented | `UC-003` · `PolyHexPiece.rotate`, `FitMoveAction.rotate`, `HexaFitScreen` |
| **FR-020** | Hexa Fit | The player shall be able to remove and relocate placed pieces freely. | Mandatory | Implemented | `UC-003` · `FitRules`, `FitMoveAction.remove`, `HexaFitScreen` |
| **FR-021** | Hexa Fit | The system shall allow unlimited undo and redo of moves. | Mandatory | Implemented | `UC-004` · `UnlimitedUndoPolicy`, `CommandHistory`, `UndoMoveUseCase`, `RedoMoveUseCase`, `HexaFitScreen` |
| **FR-022** | Hexa Fit | The system shall recognize victory when all cells of the target shape are covered. | Mandatory | Implemented | `UC-003` · `FitRules.evaluateEnd` |
| **FR-023** | Hexa Fit | The system shall assign stars based on the number of moves and elapsed time. | Mandatory | Implemented | `UC-003` · `ITimed`, `FitState`, `FitScoringPolicy`, `FitProgressModel` |

### 1.4 Variant C — Hexa Sort (Color Stacking & Merging)

| ID | Category | Requirement Description | Priority | Status | Traceability (UC / Code) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **FR-024** | Hexa Sort | The system shall provide stacks of colored tiles to be placed into empty cells. | Mandatory | Implemented | `UC-002`, `UC-003` · `ColorStack`, `PlaceStackMove`, `SortPieceSource`, `SortFactory`, `HexaSortScreen` |
| **FR-025** | Hexa Sort | The system shall identify adjacent stacks whose top color allows tile transfers. | Mandatory | Implemented | `UC-003` · `SortRules`, `HexBoard.getNeighbors` |
| **FR-026** | Hexa Sort | The system shall execute tile transfers toward the adjacent stack with the highest count of the matching color, including cascading transfers. | Mandatory | Implemented | `UC-003` · `SortRules.resolve` |
| **FR-027** | Hexa Sort | The system shall remove stacks from the board once they accumulate 10 tiles of the same color. | Mandatory | Implemented | `UC-003` · `SortRules.resolve`, `GameEventType.stackMerged` |
| **FR-028** | Hexa Sort | The system shall track completed goals and determine victory upon reaching the level's target goal count. | Mandatory | Implemented | `UC-003` · `SortState`, `SortRules.evaluateEnd`, `SortScoringPolicy`, `SortProgressModel` |
| **FR-029** | Hexa Sort | The system shall identify defeat when the board becomes completely full with no valid moves remaining. | Mandatory | Implemented | `UC-003` · `SortRules.evaluateEnd` |

### 1.5 Variant D — Hexa Merge (6-Direction Numerical Merge)

| ID | Category | Requirement Description | Priority | Status | Traceability (UC / Code) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **FR-030** | Hexa Merge | The player shall be able to swipe tiles (or use 6-direction controls) in any of the six hexagonal directions. | Mandatory | Implemented | `UC-040` · `SlideMove`, `HexDirection`, `HexaMergeScreen` |
| **FR-031** | Hexa Merge | The system shall merge colliding tiles of equal value into a single tile with double the value. | Mandatory | Implemented | `UC-040` · `MergeTile`, `IMergeable<T>`, `TileMerger`, `MergeRules` |
| **FR-032** | Hexa Merge | The system shall spawn a new tile with a value of 2 or 4 in a random empty cell after each valid move. | Mandatory | Implemented | `UC-040` · `MergePieceSource`, `MergeRules.apply`, `IRandomSeeded` |
| **FR-033** | Hexa Merge | The system shall calculate the score by summing the values produced by each merge. | Mandatory | Implemented | `UC-040` · `MergeScoringPolicy`, `MergeState` |
| **FR-034** | Hexa Merge | The system shall recognize victory when the target tile value (e.g., 2048) is reached. | Mandatory | Implemented | `UC-040` · `MergeRules.evaluateEnd` |
| **FR-035** | Hexa Merge | The system shall recognize defeat when no moves remain that can alter the board state. | Mandatory | Implemented | `UC-040` · `MergeRules.evaluateEnd` |
| **FR-036** | Hexa Merge | The system shall allow undoing the last single move. | Mandatory | Implemented | `UC-041` · `SingleStepUndoPolicy`, `CommandHistory`, `UndoMoveUseCase` |

### 1.6 Progress, Persistence, Settings & Client-Backend Sync

| ID | Category | Requirement Description | Priority | Status | Traceability (UC / Code) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **FR-037** | Progress / UI | The system shall allow level selection in Hexa Fit and Hexa Sort. | Mandatory | Implemented | `UC-050` · `ListLevelsUseCase`, `GetLevelUseCase`, `ILevelRepository<TPiece>`, `HexaFitLevelsScreen`, `HexaSortLevelsScreen` |
| **FR-038** | Auth / UI | The system shall allow the user to log in, register, or play as a guest when opening the suite for the first time. | Mandatory | Implemented | `UC-051` · `LoginUseCase`, `RegisterUserUseCase`, `AuthApiAdapter`, `SessionLocalAdapter`, `AuthViewModel`, `AuthScreen` |
| **FR-054** | Auth / UI | Registration requires a unique username of 3 to 20 ASCII letters, digits, or underscores. Trim and lowercase before sending it. Login uses email and password. Both auth responses include username. Home and the leaderboard show usernames as player labels. | Mandatory | Implemented | `UC-051` · `AuthCredentials`, `AuthApiAdapter`, `SessionLocalAdapter`, `AuthScreen`, `HomeScreen`, `LeaderboardScreen` |
| **FR-039** | Progress / UI | The system shall display player progress and locked levels. | Mandatory | Implemented | `UC-050` · `PlayerProgress`, `IProgressRepository`, `HexaFitLevelsScreen`, `HexaSortLevelsScreen` |
| **FR-040** | Persistence | The system shall locally persist completed levels, earned stars, and scores per variant. | Mandatory | Implemented | `UC-052` · `SaveProgressUseCase`, `SharedPreferencesProgressAdapter` |
| **FR-041** | Persistence | The system shall record the high score for Hexa Lines and Hexa Merge. | Mandatory | Implemented | `UC-052` · `LinesProgressModel`, `MergeProgressModel`, `GameViewModel` |
| **FR-042** | Audio / UI | The system shall play sound effects and background music with a mute toggle option. | Mandatory | Implemented | `UC-053` · `IAudioService`, `AudioPlayerAdapter`, `AudioPlayersDriver` (`AndroidAudioFocus.none` SFX mixing, Synthwave BGM + 14 WAV SFX assets), `SettingsScreen` |
| **FR-043** | Localization | The system shall allow using the application in at least Spanish and English. | Mandatory | Implemented | `UC-054` · `AppLanguage`, `AppStrings`, `SettingsScreen` |
| **FR-044** | Sync | The system shall upload local progress (and leaderboard scores) to the server at the end of each match if the user is logged in. | Mandatory | Implemented | `UC-053` · `SyncProgressUseCase`, `HydrateProgressOnAuthUseCase`, `SubmitScoreUseCase`, `ProgressSyncApiAdapter`, `LeaderboardApiAdapter`, `GameViewModel`, `LeaderboardScreen` |

---

## 2. Non-Functional Requirements (NFR)

| ID | Quality Attribute | Requirement Description | Status | Verification Criteria |
| :--- | :--- | :--- | :--- | :--- |
| **NFR-001** | **Extensibility & Reusability** | All four variants must run on a single generic engine (`GameEngine<TCell, TMove, TState>`, `HexBoard<TCell>`) without duplicating board geometry, rendering, persistence, or match flow logic. Adding a 5th variant must not require modifying existing engine code. | Implemented | Code review, `docs/EXTENSIBILITY.md`, `06_extensibilidad.mmd`, and live defense test adding a new rule/variant. |
| **NFR-002** | **Maintainability (SOLID & GoF)** | The codebase must strictly adhere to all five SOLID principles and implement GoF design patterns across Creational, Structural, and Behavioral categories (with **Strategy** and **Abstract Factory** mandatory). | Implemented | Static analysis (`flutter analyze`), UML diagrams (`docs/uml/00`–`07`), and documented examples in `README.md`. |
| **NFR-003** | **Architectural Integrity (Clean Architecture)** | The client must follow 4-layer Clean Architecture (`Infrastructure -> Interface Adapters -> Application -> Domain`). Inner layers (`lib/domain/`, `lib/application/`) must be 100% pure Dart with zero dependencies on Flutter, Riverpod, HTTP, or storage. | Implemented | Import boundary checks (zero outer imports in `domain/`/`application/`, zero `infrastructure/` imports in `presentation/`), `07_clean_capas.mmd`. |
| **NFR-004** | **Modularity (SOLID AOP)** | Cross-cutting concerns (tracing, profiling, error logging) must be separated from domain/application logic via SOLID-based AOP Decorators implementing `IUseCase<TReq, TRes>` (`TracingUseCaseDecorator`), composed in `lib/config/providers.dart` via `UseCaseDecorator`. | Implemented | Inspection of `TracingUseCaseDecorator`, `useCaseDecoratorProvider`, and AOP unit tests. |
| **NFR-005** | **Testability & Determinism** | Random piece/tile generation must be injectable and reproducible via a fixed seed (`IRandomSeeded` / `SeededRandom` injected into `IPieceSource` and `MergeRules`). The generic `GameEngine` must be tested with a fake cell type (`test double`). | Implemented | Deterministic seeded tests and fake-cell `game_engine_test.dart`. |
| **NFR-006** | **Automated Test Coverage & Quality** | All new/updated unit, integration, and widget tests must follow **Given-When-Then** (`// Given`, `// When`, `// Then`), encapsulate test logic in a **Test API (Builder)** (`[SUT]ApiTest` with `given_*`, `when_*`, `then_*`), use **Object Mother** for fixtures, and match `should_[expected_result]_when_[condition]`. | Implemented *(158/158 passing across 18 suites)* | GitHub Actions CI (`flutter analyze`, `flutter test`) and code review against `AGENTS.md`. |
| **NFR-007** | **Client Security & Secrets Hygiene** | Authenticated remote calls (`SyncProgressUseCase`, `SubmitScoreUseCase`) must require an active JWT session from `ISessionStore`. Secrets, tokens, or `.env` files must never be committed or pasted into AI prompts. | Implemented | Use-case guards, `SessionLocalAdapter`, Bearer token tests, and repository audit. |
| **NFR-008** | **Content Scalability & Configurability** | Hexa Fit (min. 15 levels) and Hexa Sort (min. 10 levels) must be loaded dynamically from external JSON/YAML configs or backend endpoints via `ILevelRepository<TPiece>` and `LevelDefinition<TPiece>`. | Implemented | 15 Fit + 12 Sort JSON-backed local levels, `LevelBuilder`, offline-first `LevelApiAdapter<TPiece>` + `SharedPreferencesLevelCacheStore` + startup `RefreshLevelsUseCase`. |
| **NFR-009** | **Internationalization (i18n)** | All user-facing text in the mobile application must support dynamic language switching between at least Spanish and English (`AppLanguage`, `AppStrings`). | Implemented | Widget tests in `test/widget/app_ui_test.dart` and manual toggle verification. |

---

## 3. Technical & Process Constraints (C)

| ID | Type | Constraint Description |
| :--- | :--- | :--- |
| **C-001** | **Client Tech Stack (Locked)** | **Flutter 3.44+ / Dart `^3.12.0`** (with native bounded generics), **Riverpod (`flutter_riverpod: ^2.5.1`)**, `audioplayers: ^6.1.0`, `http: ^1.2.2`, `shared_preferences: ^2.3.4`, `intl`, `flutter_lints: ^5.0.0`, and `mocktail: ^1.0.4`. Never add unlisted packages without explicit approval. |
| **C-002** | **Platform & Deliverable** | Mobile application targeting Android (APK/AAB) hosted on GitHub Releases (with Web/Chrome supported for rapid preview). |
| **C-003** | **Repository Structure** | Split into two independent GitHub repositories (`hexablock-frontend` and `hexablock-backend`) using small feature branches and Pull Requests. |
| **C-004** | **Version Control Standards** | All Git commit messages must be in **English** following **Conventional Commits** (`feat(...)`, `fix(...)`, `test(...)`, `docs(...)`, `refactor(...)`, `chore(...)`). |
| **C-005** | **Documentation & UML Sync** | Comprehensive English `README.md`, `docs/EXTENSIBILITY.md`, editable **Mermaid (`.mmd`)** UML sources in `docs/uml/` with rendered **`.svg`** outputs in `docs/uml/rendered/`, and a root `AI_USAGE.md` transparency log kept in sync with code/contract changes. |
| **C-006** | **Board Geometry** | Hexagonal boards must use **axial coordinates `(q, r)`** with derived `s = -q - r` (Radius 4 = 61 cells for Hexa Lines; Radius 2 = 19 cells for Hexa Sort and Hexa Merge; arbitrary closed `BoardShape` for Hexa Fit). |
| **C-007** | **No Singleton Engine** | "One generic engine" means one shared reusable `GameEngine<TCell, TMove, TState>` class instantiated per session via `IGameFactory` (Abstract Factory), never a global Singleton. |
| **C-008** | **Scoped Bounded Generics** | Apply bounded type parameters only where genuinely required: `GameSession<TState extends Object>` globally, and `IMergeable<T>` strictly scoped to `MergeTile` and `TileMerger<TCell extends IMergeable<TCell>>` (never forced onto `HexBoard<TCell>` or `GameEngine`). |
| **C-009** | **Shared Board UI & ViewModel** | All four playable screens must reuse `HexBoardWidget<TCell>` and `GameViewModel<TCell, TMove, TState, TPiece>` rather than duplicating custom painters or state notifiers per variant. |
| **C-010** | **Visual Identity (Synthwave)** | All screens and widgets must use the official Synthwave / Neon Arcade palette centralized in `AppPalette` and `AppTheme.darkSynthwave()` (`lib/presentation/theme/app_theme.dart`). |

# HexaBlock Frontend — Flutter / Dart Agent Guidelines

Stack: **Flutter 3.44+ / Dart 3.12+**, **Riverpod (MVVM)**, `http`, `shared_preferences`, `intl`, `mocktail`.

## Spec-Driven SSOT (`docs/specs/`)
- **Requirements:** `docs/specs/requirements_catalog.md` (`FR-001`–`FR-044`, `FR-051`, `NFR-001`–`NFR-009`, `C-001`–`C-010`)
- **Domain Glossary:** `docs/specs/entity_model.md` (canonical vocabulary & variant bindings)
- **Use Cases:** `docs/specs/usecases/UC-###.md` (read before implementing or modifying behavior; see `.agents/rules/` & `.agents/skills/`)

## Layer Structure (`lib/`)
1. `lib/domain/` (**Layer 1 — Pure Dart ONLY**): Zero imports from `flutter`, `riverpod`, `http`, or `shared_preferences`. Houses `geometry/`, `board/`, `engine/`, `rules/`, `pieces/`, `events/`, `commands/`, and domain models.
2. `lib/application/` (**Layer 2 — Pure Dart ONLY**): Generic use cases implementing `IUseCase<TReq, TRes>` (`StartGameUseCase`, `ApplyMoveUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `SaveProgressUseCase`, `SyncProgressUseCase`, `GetLeaderboardUseCase`, `GetLevelUseCase`, auth use cases) and output ports (`IProgressRepository`, `IProgressSyncGateway`, `ILevelRepository`, `ILeaderboardGateway`, `IAuthGateway`, `ISessionStore`, `IAudioService`).
3. `lib/presentation/` (**Layer 3 — Interface Adapters**): Riverpod ViewModels, input/DTO mappers, and screens/widgets (`flutter` allowed here and in infrastructure).
4. `lib/infrastructure/` (**Layer 4 — Frameworks & Drivers**): HTTP adapters, `SharedPreferences` local storage, audio driver, and AOP decorators (`TracingUseCaseDecorator<TReq, TRes>`).
5. `lib/config/`: Composition root wiring factories, ports, adapters, and AOP decorators.

## Engine & Variant Rules
- **Atomic Turns & Snapshots:** `HexBoard<TCell>` is mutable; provide `HexBoard<TCell>.clone()` and immutable `GameSnapshot<TCell, TState>` before applying moves so failed moves never leave partial board mutations.
- **Consistent Command Flow:** `ApplyMoveUseCase` MUST execute moves via `CommandHistory` (wrapping `MoveCommand` -> `GameEngine.processMove`), so `UndoMoveUseCase` and `RedoMoveUseCase` share one consistent history governed by `IUndoPolicy` (`NoUndoPolicy`, `SingleStepUndoPolicy`, `UnlimitedUndoPolicy`).
- **Interface Segregation (ISP):** Separate `ITimed`, `IRandomSeeded`, and bounded `IMergeable<T>` (paired with `IUndoPolicy` Strategy for undo depth) instead of bloating `IGameRules<TCell, TMove, TState>`.
- **Single Shared Board UI & ViewModel:** All four playable screens MUST reuse `HexBoardWidget<TCell>` and `GameViewModel<TCell, TMove, TState, TPiece>` rather than duplicating custom painters or turn-state notifiers per variant.
- **4 Variant Instantiations:**
  - **Hexa Lines** (`radius=4`, 61 cells, 3-piece tray, 3-axis line clear, combo/streak, no undo): `<HexColor, PlacePieceMove, LinesState>`
  - **Hexa Fit** (arbitrary closed shape, >=15 JSON levels, 60° rotation, unlimited undo/redo, stars by moves & time): `<PieceId, FitMove, FitState>`
  - **Hexa Sort** (`radius=2`, 19 cells, color stacks, cascade transfers, clear 10 matching, >=10 levels, no undo): `<ColorStack, PlaceStackMove, SortState>`
  - **Hexa Merge** (`radius=2`, 6-direction slide, merge equal tiles, seeded 2/4 spawn, 1-step undo, target/endless): `<MergeTile, SlideMove, MergeState>` (where `MergeTile implements IMergeable<MergeTile>`).

## Visual Identity & Color Palette (Synthwave / Neon Arcade)
- **Official Brand Palette (centralized in `lib/presentation/theme/app_theme.dart`):**
  - `Deep Navy` `#101426` — primary app canvas / scaffold background
  - `Midnight Purple` `#130F2D` — elevated surfaces, cards, app bar, board frame
  - `Hot Pink` `#FF4FD8` — primary accent & **Hexa Lines** variant accent
  - `Electric Cyan` `#33E7FF` — secondary accent, neon glow & **Hexa Sort** variant accent
  - `Laser Purple` `#8B5CFF` — borders, secondary glow & **Hexa Merge** variant accent
  - `Arcade Blue` `#3B82F6` — interactive blue highlights & tiles
  - `Neon Yellow` `#FFE45E` — stars, combos, best scores & **Hexa Fit** variant accent
  - `Soft White` `#F4F7FF` — primary typography & icons on dark surfaces
- **Planned Future Mascot:** **HEXI** (hexagonal robot mascot — reserved for a future iteration, not yet implemented).

## Git Branch & PR Workflow
- **No Direct Commits to `main`:** Never commit or push directly to `main`/`master`. Always check `git branch --show-current` first and work on a dedicated semantic branch (`feat/<slug>`, `fix/<slug>`, `refactor/<slug>`, `test/<slug>`, `docs/<slug>`, `chore/<slug>`), then open a Pull Request targeting `main` (see `.agents/rules/git-branch-workflow.md`).

## Required Verification Commands
Run before opening or merging any PR:
- `flutter analyze` (zero errors/warnings)
- `flutter test` (all tests pass, following `should_[expected_result]_when_[condition]`, **Given-When-Then** `// Given` / `// When` / `// Then`, **Test API** `[SUT]ApiTest` with `given_*`/`when_*`/`then_*`, and **Object Mother**; unit tests follow Khorikov's definition: "an automated test that verifies a unit of behavior, runs quickly, and does so in isolation from shared dependencies")

# AI Usage Documentation — HexaBlock Frontend

This document tracks all generative AI usage in `hexablock-frontend` in accordance with Section 7 of the project specification.

---

## 1. Tools Used

| Tool | Model / Version | Assigned Role in Team Workflow |
|---|---|---|
| **ChatGPT** | GPT-4o / GPT-5 class (session 2026-12-01) | Starter Flutter project scaffolding, axial hex geometry design, `GameSession<TState>`, initial Mermaid UML drafts, and initial team handoff summary |
| **Antigravity (Gemini)** | Gemini 4 Neon (Medium / High) | Specification & UML compliance audit, workflow configuration (`AGENTS.md`), test convention cleanup (`should_..._when_...` + AAA), UML architecture corrections & SVG rendering, `EXTENSIBILITY.md`, English `README.md`, and `AI_USAGE.md` structuring |

---

## 2. Per-Task Usage Log

### Entry 1 — Starter Geometry, Board & Initial UML Draft
- **Task / Problem:** Bootstrap the Flutter repository with pure-Dart axial hexagonal geometry (`HexCoord`, `HexGeometry`, `BoardShape`), generic `HexBoard<TCell>`, `Cell<TCell>`, initial placeholder menu, and Mermaid UML diagrams.
- **Tool:** ChatGPT
- **Prompt (faithful paraphrase):** *"Create a Flutter Clean Architecture starter for HexaBlock Suite with axial coordinates, a generic `HexBoard<TCell>`, a placeholder 4-game menu, unit tests, and Mermaid UML diagrams covering domain, variants, events, application, adapters, and Clean Architecture layers."*
- **Output Obtained:** Pure-Dart classes in `lib/domain/geometry/` and `lib/domain/board/`, `lib/main.dart`, 11 unit tests, and 6 `.mmd` files in `docs/uml/`.
- **Team Modifications:** Executed locally in Chrome and Android prep environment; replaced incompatible `RangeError.value(...)` calls with `ArgumentError.value(...)` across geometry/board validation, refined docstrings, and committed `pubspec.lock` via PR #1 (`e9fb148`).
- **Lessons Learned / Limitations:** AI-generated starter tests initially missed `should_[expected_result]_when_[condition]` naming, and `RangeError` usage had to be caught by local execution/analysis.

### Entry 2 — `GameStatus`, `GameSession<TState>` & Team Handoff
- **Task / Problem:** Implement immutable game lifecycle state (`playing`, `paused`, `won`, `lost`) with a bounded generic state parameter and document team status.
- **Tool:** ChatGPT
- **Prompt (faithful paraphrase):** *"Implement `GameStatus` and an immutable `GameSession<TState extends Object>` with `start`, `updateState`, `pause`, `resume`, and `finish`, plus 8 unit tests following `should_..._when_...` and AAA, and generate a team handoff report."*
- **Output Obtained:** `lib/domain/engine/game_status.dart`, `lib/domain/engine/game_session.dart`, `test/domain/engine/game_session_test.dart` (8 tests), and `docs/TEAM_HANDOFF_2026-12-01.md` (merged in PR #2).
- **Team Modifications:** Verified all 19 tests locally and in GitHub Actions CI (`ce2944a`, `31c56ce`).
- **Lessons Learned / Limitations:** Keep `TState extends Object` rather than forcing variant-specific bounds like `IMergeable<TCell>` onto `GameSession` or `GameEngine`.

### Entry 3 — Specification Audit, Workflow Rules, UML Corrections & Docs Compliance
- **Task / Problem:** Audit both repositories against `Enunciado_ProyectoSemestral_HexaBlockSuite_v1.0_2026-10-23.html`, establish `AGENTS.md` guardrails, align starter test conventions, fix architectural gaps in UML, render SVGs, and bring `README.md`, `EXTENSIBILITY.md`, and `AI_USAGE.md` into compliance.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Audit both repositories against `Enunciado_ProyectoSemestral_HexaBlockSuite_v1.0_2026-10-23.html` to verify UML and documentation compliance, and report all gaps before making edits. Then configure `AGENTS.md` workflow guidelines, clean up starter test naming/AAA conventions, and complete all UML and documentation deliverables."*
- **Output Obtained:** Audit report identifying UML/doc gaps; `AGENTS.md` files; updated starter tests; corrected/new `.mmd` diagrams (`01`–`07`) + rendered `.svg` files; `docs/EXTENSIBILITY.md`; English `README.md`; root `AI_USAGE.md`.
- **Team Modifications:** Team reviews all architectural contracts (`ApplyMoveUseCase -> CommandHistory`, `RedoMoveUseCase`, `HexBoard.clone()`, `MergeTile implements IMergeable<MergeTile>`, wired `TracingUseCaseDecorator`, `Hexa Fill` 5th-variant guide) before implementing the engine and chooses the final license.
- **Lessons Learned / Limitations:** Separating documentation and architecture reviews early caught major design disconnects (e.g., `ApplyMoveUseCase` bypassing `CommandHistory` and an unwired AOP decorator) before writing engine code.

### Entry 4 — Generic Core Engine, Command History, Use Cases & SOLID AOP
- **Task / Problem:** Implement the shared pure-Dart generic engine foundation, atomic snapshots, undo/redo command history, generic application use cases, and SOLID-based AOP tracing so all three team members can develop variants, UI, and backend in parallel.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Implement the core generic engine foundation (`HexBoard.clone()`, `GameSnapshot`, `IGameRules`, `IGameFactory`, ISP contracts, `GameEngine`, `GameEventBus`, `SeededRandom`, `CommandHistory` with undo policies, generic application use cases, and `TracingUseCaseDecorator` AOP) with AAA unit tests using a fake cell type."*
- **Output Obtained:** `HexBoard.clone()`, `GameSnapshot`, `MoveResult`, `RuleResolution`, `PlayerProgress`, `LevelDefinition`, `GameEventBus`, `SeededRandom`, `GameEngine<TCell, TMove, TState>`, `MoveCommand`, `CommandHistory` (`NoUndoPolicy`, `SingleStepUndoPolicy`, `UnlimitedUndoPolicy`), `lib/domain/contracts/*`, `lib/application/*`, `TracingUseCaseDecorator`, and 21 new AAA unit tests (40/40 passing).
- **Team Modifications:** Verified with `flutter analyze` (caught and removed an unused optional constructor parameter in `_FakeMove`) and `flutter test` (`40/40` tests passing).
- **Lessons Learned / Limitations:** Keeping `HexBoard.clone()` + `GameSnapshot` atomic before `GameEngine.processMove` mutates cells guarantees clean rollback if rules fail mid-turn and keeps `CommandHistory` undo/redo deterministic.

### Entry 5 — Hexa Lines Variant & Shared Piece Models
- **Task / Problem:** Implement the Hexa Lines endless puzzle variant on top of the generic `GameEngine`, including 3-axis line clearing, multi-line combos, streak bonuses, 3-piece tray replenishment, and loss detection.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Implement the Hexa Lines variant (`HexColor`, `PieceId`, `PolyHexPiece`, `PlacePieceMove`, `LinesState`, seeded `LinesPieceSource`, 3-axis `LinesRules`, `LinesScoringPolicy`, `LinesProgressModel`, and `LinesFactory`) on top of the generic engine, with AAA unit tests covering 3-axis clears, streaks, tray refill, loss detection, and seeded determinism."*
- **Output Obtained:** Shared piece models in `lib/domain/pieces/`, 8 Hexa Lines files in `lib/domain/variants/hexa_lines/`, optional `source` parameter on `IGameFactory.createInitialState`, and 9 AAA unit tests (`49/49` passing).
- **Team Modifications:** Refined the loss-detection test fixture on a radius-2 board so no pre-filled lines cleared during `resolve()`, keeping the test strictly deterministic.
- **Lessons Learned / Limitations:** Collecting all completed lines across all 3 hex axes before clearing any cell ensures multi-axis intersecting clears score their full combo bonus.

### Entry 6 — Hexa Merge Variant & Bounded-Generic `TileMerger`
- **Task / Problem:** Implement the Hexa Merge 6-direction sliding and merging variant with a scoped bounded generic (`IMergeable<T>`), seeded `2`/`4` tile spawns, 1-step undo (`SingleStepUndoPolicy`), target win, and deadlock detection.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Implement the Hexa Merge variant (`MergeTile implements IMergeable<MergeTile>`, bounded `TileMerger<TCell extends IMergeable<TCell>>`, `SlideMove`, `MergeState`, `MergePieceSource`, `MergeRules`, `MergeScoringPolicy`, `MergeProgressModel`, and `MergeFactory`) with AAA unit tests covering 6-direction slides, single-merge-per-turn, seeded determinism, win/loss states, and 1-step undo."*
- **Output Obtained:** 9 Hexa Merge files in `lib/domain/variants/hexa_merge/` and 9 AAA unit tests (`58/58` passing).
- **Team Modifications:** Verified with `flutter analyze` and cleaned up an unused `hex_coord.dart` import in `MergeFactory` and an unnecessary `is IUndoable` type check in `hexa_merge_test.dart`.
- **Lessons Learned / Limitations:** Scoping `IMergeable<T>` to `MergeTile` and `TileMerger` avoids polluting `HexBoard<TCell>` and `GameEngine` while still leveraging bounded generics where merging behavior is genuinely required.

### Entry 7 — Client Remote Use Cases, Ports & Documentation Sync
- **Task / Problem:** Complete the remaining Layer 2 client models, output ports, and use cases (`RegisterUser`, `Login`, `SyncProgress`, `GetLeaderboard`, `SubmitScore`, `GetLevel`) with AAA tests, and synchronize `README.md` and `docs/EXTENSIBILITY.md` with the implemented engine and variants.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Implement the remaining Layer 2 client models, ports, and use cases (`SyncProgressUseCase`, `GetLeaderboardUseCase`, `SubmitScoreUseCase`, `GetLevelUseCase`, `LoginUseCase`, `RegisterUserUseCase`) with AAA unit tests, and update `README.md` and `docs/EXTENSIBILITY.md` to reflect the current engine, variant, and test status."*
- **Output Obtained:** 5 DTOs in `lib/application/models/`, 4 output ports in `lib/application/ports/`, 6 use cases in `lib/application/use_cases/`, 8 AAA unit tests (`66/66` passing), and updated `README.md` and `docs/EXTENSIBILITY.md`.
- **Team Modifications:** Added shared `AuthCredentials.validate()` helper to avoid duplicating non-empty validation across `RegisterUserUseCase` and `LoginUseCase`; verified all local README links resolve on disk.
- **Lessons Learned / Limitations:** Defining pure-Dart output ports (`IAuthGateway`, `ISessionStore`, `IProgressSyncGateway`, `ILeaderboardGateway`) lets UI and backend adapters develop independently without coupling to HTTP transport.

### Entry 8 — Reusable Flutter UI Shell, Generic ViewModel & Playable Lines/Merge Screens
- **Task / Problem:** Implement the shared Layer 3/4 mobile presentation shell—including a generic `HexBoardWidget<TCell>` and `GameViewModel<TCell, TMove, TState, TPiece>`, Riverpod DI providers, infrastructure adapters, bilingual `en`/`es` strings, platform scaffolds, and playable Hexa Lines and Hexa Merge screens—without duplicating board or state logic across variants.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Implement the first Flutter UI milestone for HexaBlock Suite: create a shared generic `HexBoardWidget<TCell>` and `GameViewModel` wired through `TracingUseCaseDecorator`, add Layer 3/4 logging, audio, and local storage adapters, support English and Spanish localization, build Home, Settings, Hexa Lines, and Hexa Merge screens, generate Android/Web platform scaffolds, and add AAA widget tests."*
- **Output Obtained:** `HexBoardWidget<TCell>`, `HexLayoutMath`, `PiecePreviewWidget`, `GameDialogs`, `GameViewModel<TCell, TMove, TState, TPiece>`, Riverpod providers in `lib/config/providers.dart`, `ConsoleLogger`, `InMemoryAudioService`, `SharedPreferencesProgressAdapter`, `AppStrings` (`en`/`es`), `HomeScreen`, `SettingsScreen`, `HexaLinesScreen`, `HexaMergeScreen`, Android/Web platform scaffolds, and 5 AAA widget tests (`71/71` total passing).
- **Team Modifications:** Generated Android and Web platform targets locally (`flutter create`), tested live gameplay in Chrome, and removed the unused default `test/widget_test.dart` boilerplate file.
- **Lessons Learned / Limitations:** Centralizing board rendering and turn-state management in `HexBoardWidget<TCell>` and `GameViewModel` lets Hexa Lines and Hexa Merge share one UI pipeline and prepares future variants (Hexa Fit, Hexa Sort) as well as drag-and-drop ghost previews with minimal duplication.

### Entry 9 — Synthwave Neon Palette, Centralized `AppTheme` & Drag-and-Drop Live Ghost Preview
- **Task / Problem:** Adopt the team's official Synthwave / Neon Arcade visual identity across the Flutter UI, document the color palette in `AGENTS.md`, upgrade Hexa Lines from tap-only input to drag-and-drop with live placement preview (`HexGhostPreview`), and synchronize UML diagrams (`05` and `07`).
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Document the new Synthwave Neon Arcade color palette in `AGENTS.md`, restyle all existing Flutter screens and shared widgets to match the new palette and visual vibe, implement drag-and-drop with live ghost placement preview for Hexa Lines via the shared `HexBoardWidget<TCell>`, and update the affected UML diagrams."*
- **Output Obtained:** Palette specification in root and frontend `AGENTS.md`, centralized `AppPalette` & `AppTheme.darkSynthwave()` in `lib/presentation/theme/app_theme.dart`, inverse axial snapping in `HexLayoutMath` (`pixelToAxial`, `snapPieceOrigin`), variant-agnostic `HexGhostPreview` in `HexBoardWidget<TCell>`, `PieceDragFeedback` + drag-and-drop `DragTarget` in `HexaLinesScreen`, restyled Home/Settings/Merge/HUD widgets, updated `05_adaptadores_infraestructura` and `07_clean_capas` `.mmd`/`.svg` diagrams, and new AAA unit/widget tests.
- **Team Modifications:** Reserved the HEXI hexagonal robot mascot for a future iteration while applying the full 8-color palette immediately, and verified drag snapping and ghost rendering via widget tests and local browser testing.
- **Lessons Learned / Limitations:** Keeping `HexGhostPreview` and `HexLayoutMath.snapPieceOrigin` variant-agnostic allows both Hexa Lines and upcoming Hexa Fit to share the same live placement preview overlay without duplicating board math.

### Entry 10 — Cross-Diagram Domain UML Harmonization
- **Task / Problem:** Audit all domain UML diagrams (`01_dominio_nucleo`, `02_dominio_variantes`, `03_dominio_eventos`) for cross-diagram inconsistencies and align conflicting contracts, domain references, and rendered SVGs across `01`, `02`, `03`, `04`, and `06`.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Find all inconsistencies across the domain diagrams in `hexablock-frontend`, then plan and fix Cross-Diagram Inconsistencies #1–#5 (`IGameEventPublisher` from `03`, `IRandomSeeded` best-suited version, `GameEngine` from `01`, migrate `PlayerProgress` from `04` to `01`, replace `IUndoable` with `IUndoPolicy`, and defer #6)."*
- **Output Obtained:** Full UML inconsistency audit; updated `.mmd` sources and re-rendered `.svg` diagrams for `01_dominio_nucleo`, `02_dominio_variantes`, `03_dominio_eventos`, `04_aplicacion`, and `06_extensibilidad`.
- **Team Modifications:** Team reviewed the implementation plan, selected `domainPlan` styling for migrated `PlayerProgress` in `01_dominio_nucleo`, dropped the redundant `IUndoable` contract across code, tests, docs, and UML in favor of `IUndoPolicy` Strategy, and applied inline Mermaid `style` rules for consistent SVG coloring.
- **Lessons Learned / Limitations:** Migrating `PlayerProgress` from `04_aplicacion` to `01_dominio_nucleo` and converting its Application-layer entry into a `<<domain>>` reference restores strict Clean Architecture inward dependency direction across the UML suite.

### Entry 11 — Cross-Layer UML Harmonization (`03`, `05`, `06`, `07`) & `README.md` Sync
- **Task / Problem:** Resolve cross-layer inconsistencies across the UML suite (`GameEventBus` layer placement, `IGameEventPublisher` color/layer mismatch in `05`, `06_extensibilidad` variant labels & missing `MergeFactory`, `07_clean_capas` `AudioPlayerAdapter` target & missing domain contracts) and align `README.md`.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Walk through the Cross-Layer Diagram Inconsistencies one by one to align on a correction plan, then execute and commit the updates across UML diagrams (`03`, `05`, `06`, `07`), rendered SVGs, `README.md`, and `AI_USAGE.md`."*
- **Output Obtained:** Updated `.mmd` sources and re-rendered `.svg` diagrams for `03_dominio_eventos`, `05_adaptadores_infraestructura`, `06_extensibilidad`, and `07_clean_capas`, plus updated Layer Breakdown in `README.md`.
- **Team Modifications:** Team approved moving `GameEventBus` to Layer 1 Domain in UML and `README.md`, removing orphaned `IGameEventPublisher` from `05`, explicitly tagging variant implementation status in `06`, expanding Layer 1 `CONTRACTS` in `07`, and leaving `IRandomSeeded` grouping in `06` unchanged.
- **Lessons Learned / Limitations:** Because `StartGameUseCase` (Layer 2) defaults to `GameEventBus.new`, keeping `GameEventBus` in Layer 1 Domain (`lib/domain/events/`) across both code and UML maintains strict inward Clean Architecture dependencies.

### Entry 12 — Internal Domain UML Consistency Fixes (`01`, `02`, `03`)
- **Task / Problem:** Resolve all internal inconsistencies within each domain UML diagram (`01_dominio_nucleo`, `02_dominio_variantes`, `03_dominio_eventos`): missing generic type parameters, incomplete builder/policy contracts, disconnected domain contracts and value-object associations, and styling of shared piece models.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Walk through every internal inconsistency within each domain diagram (`01`, `02`, `03`) to agree on each fix, then update the `.mmd` sources, re-render the `.svg` files, and verify everything."*
- **Output Obtained:** Parameterized generics (`Map~HexCoord, Cell~TCell~~`, `Map~String, Object~`, `List~IGameCommand~TState~~`), added `ILevelBuilder.setLevelId` and concrete `IUndoPolicy.maxHistoryDepth`, added all missing internal associations/dependencies in `01` and `02`, moved shared piece models (`HexColor`, `PieceId`, `PolyHexPiece`) to `domainCore` in `02`, and re-rendered `01`, `02`, and `03` SVGs.
- **Team Modifications:** Team reviewed each design branch via interactive Q&A, choosing to keep `LevelBuilder` concise with `+build()`, retain `IPieceSource` and `IRandomSeeded` in `01` as core contracts, include both factory and value-object arrows in `02`, and style shared piece models as `domainCore`.
- **Lessons Learned / Limitations:** Auditing internal generic signatures and orphan nodes catches subtle contract omissions (such as `ILevelBuilder` missing `setLevelId`) before implementation begins.

### Entry 13 — `GameViewModel` DIP/AOP Refactor & Full Code-vs-UML Alignment (`00`–`07`)
- **Task / Problem:** Compare the full `hexablock-frontend` codebase against all 8 UML diagrams (`00`–`07`), evaluate trade-offs between refactoring code vs. updating UML, fix the `GameViewModel` Layer 3 -> Layer 4 AOP import violation via `UseCaseDecorator`, and synchronize all affected UML diagrams and rendered SVGs.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Compare the actual codebase with the current UML documentation, evaluate trade-offs for each inconsistency (update docs vs. refactor code), summarize per-variant helper classes rather than deleting them, and execute the approved alignment plan."*
- **Output Obtained:** Introduced `UseCaseDecorator` typedef in `lib/application/i_use_case.dart`, decoupled `GameViewModel` from `TracingUseCaseDecorator` (now composed solely in `lib/config/providers.dart`), updated widget test overrides, synchronized `00`–`05` and `07` `.mmd` sources (including `SeededRandom`, `TileMerger`, `LineMergeOutcome`, `LinesFactory`/`MergeFactory` helper notes, `SubmitScoreUseCase`, `ILogger` in Layer 2, `StartedGame<TCell, TMove, TState>`, `AppStrings`, and dashed borders for planned classes), and re-rendered all 7 updated SVGs.
- **Team Modifications:** Team reviewed the 21-item trade-off matrix and requested summarizing per-variant helper classes via factory notes (`LinesFactory`, `MergeFactory`) rather than omitting them.
- **Lessons Learned / Limitations:** Injecting a generic `UseCaseDecorator` function from the composition root (`lib/config/providers.dart`) eliminates Layer 3 -> Layer 4 coupling while keeping per-session use case creation clean inside `GameViewModel`.

### Entry 14 — Spec-Driven Use Cases (`UC-001`..`UC-053`) & Frontend Layer 2 Completion
- **Task / Problem:** Establish executable Spec-Driven Use Case contracts (`docs/specs/usecases/UC-###.md`), implement all 7 missing frontend Layer 2 use cases, fix 5 behavioral discrepancies discovered during the correspondence audit, and add Given-When-Then + Test API + Object Mother unit tests.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Plan and write the Spec-Driven use case contracts (`UC-001`..`UC-053`), implement all missing frontend use cases (`GetProgress`, `FetchRemoteProgress`, `ListLevels`, `GetAuthSession`, `Logout`, `PauseGame`, `ResumeGame`), fix the 5 improper frontend use-case behaviors (`MergeFactory` seeded board, monotonic `SaveProgress`, guest-safe `SyncProgress`, 8-char registration password, leaderboard input guards), add GWT/Test-API tests, and sync UML/SVGs."*
- **Output Obtained:** 9 UC specification documents in `docs/specs/usecases/`, `PlayerProgress.merge()`, `IGameFactory.createBoard({level, rng})`, 7 new use cases in `lib/application/use_cases/`, updated `GameViewModel` (`GetProgressUseCase`, `pause()`, `resume()`), Given-When-Then + Test API + Object Mother suite (`test/application/use_cases_gwt_test.dart`), and re-rendered UML SVGs (`00`, `02`, `04`, `07`).
- **Team Modifications:** Team approved the guest-safe `SyncProgressUseCase` contract (`SyncResult(synced: false)` instead of throwing `StateError`) and the 8-character password rule aligned with `hexablock-backend`.
- **Lessons Learned / Limitations:** Auditing code use cases against `requirements_catalog.md` exposed subtle defects (such as `MergeFactory.createBoard()` ignoring `StartGameRequest.seed` and `SaveProgressUseCase` overwriting prior levels/stars) that are now permanently guarded by specs and tests.

### Entry 15 — Agentic Engineering Harness: `.agents/` Rules, Skills & 3-Layer Deterministic Guardrails
- **Task / Problem:** Implement Steps 2–5 of the Agentic Engineering + Spec-Driven methodology across the repository: concise `always_on` and `glob`-scoped `.agents/rules/`, progressive-disclosure `.agents/skills/`, and zero-dependency Node.js deterministic guardrails enforced at agent runtime (`.agents/hooks.json` `PreToolUse`), local Git commits (`.githooks/pre-commit`), and GitHub Actions CI (`.github/workflows/ci.yml`).
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Propose and implement Steps 2 & 3 (`.agents/rules/` and `.agents/skills/`) and Step 5 (deterministic guardrails across `.agents/hooks.json`, `.githooks/pre-commit`, and `.github/workflows/ci.yml`), ensuring existing legacy AAA test suites are not broken before their planned Given-When-Then refactor."*
- **Output Obtained:** 4 scoped rules in `.agents/rules/`, 3 procedural skills in `.agents/skills/`, strict protojson `PreToolUse` hook (`.agents/hooks.json` + `.agents/scripts/pre_tool_guard.mjs`), full-repository scanner (`.agents/scripts/check_guardrails.mjs`), versioned `.githooks/pre-commit`, and CI guardrail step in `.github/workflows/ci.yml`.
- **Team Modifications:** Team approved wiring all three enforcement checkpoints in both repositories, adopted the branch-aware force-push policy (blocking `--force`/`-f` always and `--force-with-lease` targeting `main`/`master`), and gated repo-wide `// Given`/`// When`/`// Then` comment checks behind `ENFORCE_GWT_REPO_WIDE = false` until legacy AAA tests are migrated while enforcing `should_` test naming immediately.
- **Lessons Learned / Limitations:** Pairing probabilistic Markdown rules with zero-dependency `.mjs` code gates ensures Clean Architecture inward imports, secret hygiene, and destructive Git commands are blocked deterministically in `< 30 ms` before code reaches Git history.

### Entry 16 — Khorikov Unit Test Refactor & Repo-Wide Given-When-Then / `[SUT]ApiTest` Migration
- **Task / Problem:** Codify Khorikov's unit test definition (*"an automated test that verifies a unit of behavior, runs quickly, and does so in isolation from shared dependencies"*) across workspace and repository guidelines, refactor all 14 frontend test suites (`test/domain/**`, `test/application/**`, `test/widget/**`) to eliminate shared global dependencies and legacy AAA/inline test logic, and activate repo-wide `ENFORCE_GWT_REPO_WIDE` guardrail enforcement.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Enforce Khorikov's definition of a unit test ('an automated test that verifies a unit of behavior, runs quickly, and does so in isolation from shared dependencies') across the configuration files and refactor all tests in both repositories according to that definition."*
- **Output Obtained:** Updated `.agents/rules/testing-standards.md` and `AGENTS.md`; created shared isolated fakes (`test/application/doubles/`, `test/domain/doubles/`), Object Mothers (`DomainCoreMother`, `HexaLinesMother`, `HexaMergeMother`, `WidgetUiMother`), and `[SUT]ApiTest` builders (`domain_core_api_tests.dart`, `hexa_lines_api_tests.dart`, `hexa_merge_api_tests.dart`, `app_ui_api_tests.dart`); removed global `SharedPreferences.setMockInitialValues({})` and platform channel audio side effects from widget tests in favor of per-test `ProviderScope` overrides; extracted pure projection math tests into `test/widget/hex_layout_math_test.dart`; and flipped `ENFORCE_GWT_REPO_WIDE = true` in `.agents/scripts/check_guardrails.mjs`.
- **Verification / Limitations:** `node .agents/scripts/check_guardrails.mjs` passed across all 130 Dart files and 14 test suites (`0` errors) alongside static import/signature/lint auditing; full `flutter analyze` and `flutter test` execution runs in CI or a local shell with the Flutter 3.44.x SDK installed (`flutter` binary is not installed on this Windows host).

### Entry 17 — Hexa Fit Variant, `LevelBuilder`, 15 Solvable Levels & Playable UI
- **Task / Problem:** Implement the complete Hexa Fit exact-fit puzzle variant (`FR-017`–`FR-023`, `FR-037`, `FR-039`, `NFR-008`) on top of the shared generic `GameEngine` with zero modifications to core engine classes, including `LevelBuilder<TPiece>`, 15 mathematically verified solvable levels with JSON serialization, level selector with star/lock progress, and playable screen with drag-and-drop ghost preview, 60° rotation, free removal, pause/resume timer, and unlimited undo/redo.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Add the HexaFit variant with all of its functionalities."*
- **Output Obtained:** `ILevelBuilder`/`LevelBuilder` (`lib/domain/contracts/i_level_builder.dart`, `lib/domain/levels/level_builder.dart`), 8 Hexa Fit domain files (`lib/domain/variants/hexa_fit/*`), `LocalFitLevelRepository` (`lib/infrastructure/levels/local_fit_level_repository.dart`), enabled `'hexa-fit'` in `defaultGameVariants`, Riverpod providers in `lib/config/providers.dart`, bilingual EN/ES strings in `lib/l10n/app_strings.dart`, `HexaFitLevelsScreen` and `HexaFitScreen` reusing `HexBoardWidget<PieceId>` and `GameViewModel`, 13 GWT + `[SUT]ApiTest` + Object Mother domain tests (`test/domain/variants/hexa_fit/`), widget test in `test/widget/app_ui_test.dart`, and synced specs/UMLs (`requirements_catalog.md`, `entity_model.md`, `00`/`02`/`06` `.mmd`, `README.md`).
- **Verification / Limitations:** Passed `node .agents/scripts/check_guardrails.mjs` with `0` errors across all Dart files and test suites, and re-rendered & XML-validated `00_dominio_unificado.svg`, `02_dominio_variantes.svg`, and `06_extensibilidad.svg` via `mmdc`; full `flutter analyze` and `flutter test` run in CI or an environment with Flutter 3.44.x installed.

### Entry 18 — Hexa Sort Variant, 12-Level Catalog, Cascading Resolution & Playable UI
- **Task / Problem:** Implement the complete Hexa Sort color-stacking variant (`FR-024`–`FR-029`, `FR-037`, `FR-039`, `FR-040`, `NFR-005`, `NFR-008`) on top of the shared generic `GameEngine` with zero edits to core engine classes, including `ColorStack`, `PlaceStackMove`, `SortState`, `SortPieceSource`, `SortRules` (adjacent highest-count transfers, multi-step cascades, 10-tile same-color clear with `GameEventType.stackMerged`, goal victory & full-board defeat), `SortScoringPolicy`, `SortProgressModel`, `SortLevelCatalog` (12 balanced radius-2 levels + lossless JSON codec), `SortFactory` (`NoUndoPolicy`), `LocalSortLevelRepository`, and reusable Synthwave UI screens.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Add the HexaSort variant with all of its functionalities."*
- **Output Obtained:** 9 pure-Dart Hexa Sort domain files (`lib/domain/variants/hexa_sort/*`), `LocalSortLevelRepository` (`lib/infrastructure/levels/local_sort_level_repository.dart`), enabled `'hexa-sort'` in `defaultGameVariants`, Riverpod providers in `lib/config/providers.dart`, optional layered `stackColors` rendering in `HexBoardWidget<TCell>`, `ColorStackPreviewWidget`/`ColorStackDragFeedback`, `HexaSortLevelsScreen`, `HexaSortScreen` reusing `HexBoardWidget<ColorStack>` and `GameViewModel`, bilingual EN/ES strings, 12 isolated GWT + `[SUT]ApiTest` + Object Mother domain tests (`test/domain/variants/hexa_sort/`), updated `SelectVariantUseCase` tests, widget test in `test/widget/app_ui_test.dart`, and synced specs/UMLs (`requirements_catalog.md`, `entity_model.md`, `UC-001`, `00`/`02`/`06` `.mmd` + `.svg`, `README.md`, `docs/EXTENSIBILITY.md`).
- **Verification / Limitations:** Passed `node .agents/scripts/check_guardrails.mjs` with `0` errors across all Dart files and test suites, and re-rendered & XML-validated `00_dominio_unificado.svg`, `02_dominio_variantes.svg`, and `06_extensibilidad.svg` via `mmdc`; full `flutter analyze` and `flutter test` run in CI or an environment with Flutter 3.44.x installed.

### Entry 19 — HTTP/Session Adapters, Auth/Leaderboard/Pause UI & Docs/SVG Sync
- **Task / Problem:** Complete client-server integration adapters, account authentication, global/per-level leaderboard UI, pause/resume parity across all four variants, and synchronize rendered UML SVGs, `README.md`, and `AI_USAGE.md` after merging PR #8.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Implement the HTTP API adapters and local session store for backend sync, add Auth, Leaderboard, and Pause/Resume UI across all four games, then re-render the updated UML diagram and sync `README.md` and `AI_USAGE.md` with verified test results."*
- **Output Obtained:** `HttpClientDriver`, `ApiException`, `SessionLocalAdapter`, `AuthApiAdapter`, `ProgressSyncApiAdapter`, `LeaderboardApiAdapter`, `LevelApiAdapter`, `AuthViewModel`, `AuthScreen`, `LeaderboardScreen`, pause/resume controls across all 4 playable screens, post-match progress/score sync hooks in `GameViewModel`, `http_and_session_adapters_test.dart`, expanded `app_ui_test.dart`, re-rendered `docs/uml/rendered/05_adaptadores_infraestructura.svg`, and synchronized `README.md` (`133/133` passing tests).
- **Team Modifications:** Verified all HTTP DTO contracts against `hexablock-backend` OpenAPI schemas (`AuthResponse`, `ProgressRecord`, `ScoreRecord`, `LevelRecord`), re-rendered `05_adaptadores_infraestructura.svg`, and confirmed `check_guardrails.mjs`, `flutter analyze`, and `flutter test` (`133/133` passing).
- **Lessons Learned / Limitations:** Unwrapping the `{ success, data, message }` response envelope inside one shared `HttpClientDriver` prevents duplicated HTTP/error logic across the four API adapters and lets guest/offline play fall back gracefully when offline.

### Entry 20 — Synthwave Audio Assets, `AudioPlayerAdapter` & Full-Action SFX/BGM Integration
- **Task / Problem:** Replace the silent/system-click `InMemoryAudioService` stub with real looping Synthwave background music and crisp retro sound effects across every UI interaction, move, rotation, undo/redo, pause/resume, line/stack/tile clear, and win/loss transition behind `IAudioService`.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Implement a real audio player adapter (`audioplayers`) and synthesize royalty-free Synthwave `.wav` assets for looping background music and distinct sound effects across every user and game action, following Clean Architecture, Given-When-Then / Test API tests, and UML sync."*
- **Output Obtained:** 15 synthesized 16-bit PCM `.wav` assets in `assets/audio/` (`bgm_synthwave.wav` + 14 distinct SFX), extended pure-Dart `IAudioService` & `AudioEffectIds` (`lib/application/ports/i_audio_service.dart`), Layer 4 `AudioPlayersDriver` (`package:audioplayers` pooled SFX bank + looping BGM player) and `AudioPlayerAdapter` (with automatic Web autoplay retry and mute persistence), Riverpod DI wiring (`lib/config/providers.dart`), app lifecycle BGM pause/resume (`lib/main.dart`), action/event hooks across `GameViewModel` and all 10 presentation screens, 5 Given-When-Then + `AudioPlayerAdapterApiTest` + `AudioMother` unit tests (`test/infrastructure/audio_player_adapter_test.dart`), and updated `04_aplicacion` / `05_adaptadores_infraestructura` UMLs, `README.md`, and `AI_USAGE.md`.
- **Team Modifications:** Synthesized original deterministic `.wav` audio tracks locally to avoid external licensing ambiguity, wrapped `AudioPlayers` behind `IAudioDriver` so unit/widget tests remain completely isolated from platform audio channels, and added automatic BGM retry on user gesture for browser autoplay policies.
- **Lessons Learned / Limitations:** Separating `IAudioDriver` (`AudioPlayersDriver`) from `AudioPlayerAdapter` lets every mute, autoplay-retry, SFX-mapping, and lifecycle rule run deterministically in milliseconds under `flutter test`, while `InMemoryAudioService`/`FakeAudioService` keep widget tests free of platform plugin noise.

### Entry 21 — FR-054 Frontend Username Registration
- **Tool:** OpenAI Codex.
- **Objective:** Integrate the mandatory username registration contract into the Flutter client.
- **Prompt (faithful paraphrase):** Add a validated registration-only username, handle authentication response and conflict fields, retain old local sessions, and update tests and architecture documentation without touching the backend or game mechanics.
- **Results:** Registration credentials normalize usernames in the application layer. The HTTP adapter maps 400 and 409 failures to localized UI states, and session storage remains compatible with JSON saved before FR-054. Two Mermaid diagrams and their SVGs were updated.
- **Human involvement:** The user supplied the wire contract and reported verifying backend registration and migration in pgAdmin. This frontend pass used isolated test doubles.
- **Verification:** Guardrails passed and all 151 Flutter tests passed. On Flutter 3.50.1, standard analysis exited with 17 informational deprecations for existing Material imports. Analysis with `--no-fatal-infos` passed with zero errors or warnings. Both regenerated SVGs parsed as XML.
- **Limitations:** Live frontend-to-backend authentication was not exercised in this pass. The client expects username in successful HTTP responses and accepts legacy local sessions without it.

### Entry 22 — FR-054 Username Labels in Home and Rankings
- **Tool:** OpenAI Codex.
- **Objective and prompt (faithful paraphrase):** Display usernames on Home and the leaderboard, retain user IDs for identity, and support sessions saved before username existed.
- **Results:** Home shows username, the localized Account label for a legacy session, or Guest mode. The leaderboard adapter and screen use the required username in the public response. The user requested that both working trees remain local and that existing game behavior be preserved.
- **Verification:** Guardrails passed and all 153 Flutter tests passed, including restored sessions and ranking labels. Analysis passed with `--no-fatal-infos`; Flutter 3.50.1 reported the 17 existing Material import deprecations as informational diagnostics. Both updated SVGs were regenerated and parsed as XML.
- **Limitations:** The frontend suite used test doubles. Live integration with PostgreSQL was outside this pass.

### Entry 23 — FR-054 Signed-In Account Card
- **Tool:** OpenAI Codex.
- **Objective and prompt (faithful paraphrase):** Display the session username in the signed-in account card, use the localized Account label for legacy sessions, and audit other visual identity labels.
- **Results:** The account card uses the same identity policy as Home. Widget tests verify named and legacy sessions, including the absence of both email and user ID from the card. Home and the leaderboard already use usernames as their visible player labels.
- **Verification:** Guardrails and all 154 Flutter tests passed. Standard analysis reported 17 existing Material import deprecations as informational diagnostics. Analysis with `--no-fatal-infos` passed with zero errors or warnings.

### Entry 24 — Arcade Title Screen, Ambient Particles, Faceted Board Animations & Cabinet HUD
- **Task / Problem:** Elevate the visual presentation with a Synthwave "PRESS TO START" opening screen featuring a smooth BGM fade-in, ambient floating particles + perspective grid across menus and boards, directional slide/merge/clear animations inside `HexBoardWidget<TCell>`, glossy faceted hex gems, tabular HUD chips, floating combo/merge callouts, and a 6-way hexagonal compass pad for Hexa Merge.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Build a Synthwave arcade UI upgrade in two stages: first add `ArcadeBackdrop` ambient particles and a 'PRESS TO START' `TitleScreen` where background music fades in directly on the title screen without extra booming intro SFX, then upgrade `HexBoardWidget<TCell>` with glossy faceted hex tiles, directional slide/merge and clear-burst animations, `ArcadeBoardFrame`, tabular HUD chips, floating event callouts, and a 6-way compass pad for Hexa Merge."*
- **Output Obtained:** 1800 ms quadratic ease-in BGM fade-in in `AudioPlayerAdapter` paired with Web `AudioContext` timeout guard in `AudioPlayersDriver` and non-flat `TitleScreen` BGM entry (`lib/presentation/screens/title_screen.dart`), `ArcadeBackdrop` (`lib/presentation/widgets/arcade_backdrop.dart`), `ambientAnimationsProvider` (test-isolated), upgraded `HexBoardWidget<TCell>` (directional slide interpolation, elastic placement pop, merge shockwaves, radial vertex clear sparks, faceted jewel tiles), `ArcadeBoardFrame` + `ArcadeCalloutOverlay` + tabular `GameHudChip` (`lib/presentation/widgets/game_dialogs.dart`), 6-way compass pad on `HexaMergeScreen`, 2 new Given-When-Then tests (`140/140` passing), and updated `05_adaptadores_infraestructura` UML, `README.md`, and `AI_USAGE.md`.
- **Team Modifications:** Kept all animations strictly inside Layer 4 (`HexBoardWidget<TCell>`, `ArcadeBackdrop`, `ArcadeCalloutOverlay`) so Layer 1 engine & variant rules stayed untouched, used finite one-shot controllers for board/callout animations, and gated continuous ambient tickers behind `ambientAnimationsProvider` so widget tests never hang.
- **Lessons Learned / Limitations:** Performing board-diff transition estimation inside `HexBoardWidget.didUpdateWidget` via `animationRevision` and optional `slideDirection` adds tactile juice across all four games without duplicating animation logic per variant.

### Entry 25 — FR-054 and Arcade Integration
- **Tool:** OpenAI Codex.
- **Objective and prompt (faithful paraphrase):** Resolve the local merge conflicts while preserving FR-054 and the arcade features from PR #12. Leave staging and merge completion to the user.
- **Results:** Preserved both histories in this log, regenerated the infrastructure SVG from the merged Mermaid source, and added widget coverage for a restored username displayed after the TitleScreen-to-Home transition.
- **Verification:** The merged working tree passed Flutter analysis with `--no-fatal-infos` and all 157 Flutter tests. Software integration was verified with isolated test doubles.

### Entry 26 — Production Render API Default, Android AudioFocus Fix, Synthwave App Icon, Automated APK Releases & Final Docs Sync
- **Task / Problem:** Point the client by default to the live Render + Neon backend, fix Android background music stopping when sound effects play, replace default Flutter launcher icons with a Synthwave HexaBlock icon and app label, automate APK builds via GitHub Releases, and synchronize READMEs and screenshots.
- **Tool:** Antigravity (Gemini)
- **Prompt (faithful paraphrase):** *"Wire the frontend client to the live Render server by default, set the app name and Synthwave launcher icon, fix the Android bug where SFX stops BGM, automate Android APK releases directly in GitHub Actions, and update all documentation with the real Android UI screenshots."*
- **Output Obtained:** Updated `apiBaseUrlProvider` default in `lib/config/providers.dart` to `https://hexablock-backend-ugom.onrender.com`; set `android:label="HexaBlock"` in `android/app/src/main/AndroidManifest.xml`; configured `bgmAudioContext` (`AndroidAudioFocus.gain`) and `sfxAudioContext` (`AndroidAudioFocus.none`) in `lib/infrastructure/audio/audio_players_driver.dart` with a new Given-When-Then test (`should_not_steal_android_audio_focus_when_configuring_sfx_and_bgm_contexts`); generated Synthwave 3D-hex cluster launcher icons across Android `mipmap-*` and Web targets; created `.github/workflows/release-apk.yml` publishing `HexaBlock-v0.1.0.apk` to GitHub Releases; added Android screenshots under `docs/screenshots/`, linked `00_dominio_unificado` in `README.md`, and updated `AI_USAGE.md`.
- **Team Modifications:** Caught an `AudioContextIOS` assertion during unit testing (`AVAudioSessionCategory.ambient` disallows `mixWithOthers`) and simplified the iOS context before release; verified on a physical Android device (`v0.1.0`) and via GitHub Actions CI/Release pipelines.
- **Lessons Learned / Limitations:** Setting explicit `AudioContextAndroid(audioFocus: AndroidAudioFocus.none)` on transient SFX players prevents Android's `AudioManager` from revoking music focus from the looping BGM player, while automating `flutter build apk --release` in GitHub Actions ensures reproducible signed-debug APKs without committing large binaries to git.

---

### Entry 27 — Final Cross-Repository Documentation Review (2026-12-14)

- **Tool:** OpenAI Codex.
- **Objective and request summary:** Reconcile both HexaBlock Suite README files with the current code, requirements, UML, and tooling. Align the structure and repository links while preserving the academic material and limiting edits to README and AI usage documentation.
- **Result:** Reviewed the Flutter app shell, providers, level and session adapters, CI, Android configuration, specs, and UML references. Updated the feature inventory, startup refresh and offline cache documentation, username display, local and APK commands, and GoF classification. Removed a dated test count and obsolete platform bootstrap instructions while keeping the diagram and example references.
- **Human involvement:** The project team defined the scope, supplied prior local migration evidence, and retained ownership of the license and final review.
- **Verification and limits:** Ran the repository guardrail script and checked README link targets and anchors locally. Reviewed install, run, and test commands against the repository configuration. This documentation pass did not run the application or test suites, build an APK, verify a hosted service, or connect to PostgreSQL.

## 3. Critical Evaluation

- **Approximate Percentage of AI-Assisted Code & Docs:** ~85–90% of the initial scaffolding, test boilerplate, UML Mermaid syntax, and documentation drafts were generated with AI assistance, with 100% reviewed, tested, or modified by the team.
- **Incorrect / Suboptimal AI Outputs Caught and Fixed:**
  1. *Type error in geometry validation:* Initial AI code used `RangeError.value(...)` for coordinate/board errors, which was corrected to `ArgumentError.value(...)` after local testing.
  2. *Disconnected `CommandHistory` in UML:* Initial `04_aplicacion.mmd` wired `ApplyMoveUseCase` directly to `GameEngine` instead of `CommandHistory`, which would have left `UndoMoveUseCase` with an empty undo stack. Fixed in UML V5.
  3. *Over-broad generic constraint risk:* Care was taken not to apply `IMergeable<TCell>` globally to `HexBoard`/`GameEngine`, scoping it strictly to Hexa Merge's `MergeTile` / `MergeRules`.
  4. *Missing deliverables & wrong paths:* Initial AI scaffolding placed `AI_USAGE.md` under `docs/` instead of the repo root, omitted `docs/EXTENSIBILITY.md` and `06_extensibilidad.mmd`, wrote `README.md` in Spanish, and omitted rendered diagram images. All fixed in this pass.
- **Team Reflection on Productivity & Code Quality:** AI significantly accelerated initial setup, axial coordinate math verification, and Mermaid UML iteration, allowing the team to focus on Clean Architecture boundaries and variant design. However, strict human verification against the specification and local test execution proved essential—without systematic auditing, subtle architectural disconnects (`ApplyMoveUseCase`, floating AOP decorators) and compliance gaps (README language, root `AI_USAGE.md`) would have slipped into the final delivery.

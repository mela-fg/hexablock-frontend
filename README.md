# HexaBlock Suite — Flutter Mobile Client

[![Flutter CI](https://github.com/mela-fg/hexablock-frontend/actions/workflows/ci.yml/badge.svg)](https://github.com/mela-fg/hexablock-frontend/actions/workflows/ci.yml)
[![Release Android APK](https://github.com/mela-fg/hexablock-frontend/actions/workflows/release-apk.yml/badge.svg)](https://github.com/mela-fg/hexablock-frontend/actions/workflows/release-apk.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.44.x-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.12+-0175C2?logo=dart)
![Tests](https://img.shields.io/badge/Tests-158%20passing-brightgreen)
![License](https://img.shields.io/badge/License-Pending%20Team%20Decision-lightgrey)

**Four hexagonal puzzle games powered by a single generic Clean Architecture engine.**

---

## Description

**HexaBlock Suite** unifies four casual hexagonal puzzle variants (**Hexa Lines**, **Hexa Fit**, **Hexa Sort**, and **Hexa Merge**) inside a single Flutter mobile application without duplicating board geometry, turn orchestration, undo/redo history, scoring pipelines, or persistence.

| Dimension | Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
|---|---|---|---|---|
| **Cell Type (`TCell`)** | `HexColor` | `PieceId` | `ColorStack` | `MergeTile` (`IMergeable<MergeTile>`) |
| **Board Shape** | Hexagon (radius 4, 61 cells) | Arbitrary closed figure per level | Hexagon (radius 2, 19 cells) | Hexagon (radius 2, 19 cells) |
| **Move Type (`TMove`)** | `PlacePieceMove` | `FitMove` (`place` / `remove` / `rotate` 60°) | `PlaceStackMove` | `SlideMove` (6 directions) |
| **Resolution Rule** | Clear completed lines across 3 axes | Coverage validation (exact fit) | Cascade adjacent top-color transfers | Collide & merge equal tiles |
| **Piece Source (`TPiece`)** | Seeded 3-piece tray (`IPieceSource`) | Fixed level pieces (`>=15` levels) | Seeded color stacks (`>=10` levels) | Seeded `2` / `4` tile spawns |
| **End Condition** | No tray piece fits on board | All shape cells covered | Target goals met / board full | Target tile reached / no valid slides |
| **Progress Model** | High score (`IProgressModel`) | Levels with stars (moves + time) | Levels completed | High score (`IProgressModel`) |
| **Undo / Redo** | None (`NoUndoPolicy`) | Unlimited (`UnlimitedUndoPolicy`) | None (`NoUndoPolicy`) | 1 step (`SingleStepUndoPolicy`) |

### Technologies
- **Client Framework:** Flutter 3.44.x / Dart 3.12+
- **State Management:** Riverpod (MVVM presentation layer)
- **Persistence & Networking:** `shared_preferences`, `http`, `intl`
- **Testing:** `flutter_test`, `mocktail`

### Current Implementation Status (2026-12-13)
- **Implemented & Verified (`158/158` passing unit, adapter, and widget tests across 18 suites):**
  - Axial hex geometry: [hex_coord.dart](lib/domain/geometry/hex_coord.dart), [hex_geometry.dart](lib/domain/geometry/hex_geometry.dart), [hex_axis.dart](lib/domain/geometry/hex_axis.dart), [hex_direction.dart](lib/domain/geometry/hex_direction.dart), [board_shape.dart](lib/domain/geometry/board_shape.dart)
  - Generic board & cloning: [cell.dart](lib/domain/board/cell.dart), [hex_board.dart](lib/domain/board/hex_board.dart)
  - Generic engine, session, snapshots, RNG & contracts: [game_status.dart](lib/domain/engine/game_status.dart), [game_session.dart](lib/domain/engine/game_session.dart), [game_snapshot.dart](lib/domain/engine/game_snapshot.dart), [game_engine.dart](lib/domain/engine/game_engine.dart), [seeded_random.dart](lib/domain/engine/seeded_random.dart), [i_game_rules.dart](lib/domain/contracts/i_game_rules.dart), [i_game_factory.dart](lib/domain/contracts/i_game_factory.dart), [i_mergeable.dart](lib/domain/contracts/i_mergeable.dart)
  - Commands, undo policies & Observer events: [command_history.dart](lib/domain/commands/command_history.dart), [move_command.dart](lib/domain/commands/move_command.dart), [undo_policies.dart](lib/domain/commands/undo_policies.dart), [game_event_bus.dart](lib/domain/events/game_event_bus.dart)
  - Application use cases, output ports & SOLID AOP: [i_use_case.dart](lib/application/i_use_case.dart), [start_game_use_case.dart](lib/application/use_cases/start_game_use_case.dart), [apply_move_use_case.dart](lib/application/use_cases/apply_move_use_case.dart), [undo_move_use_case.dart](lib/application/use_cases/undo_move_use_case.dart), [redo_move_use_case.dart](lib/application/use_cases/redo_move_use_case.dart), [pause_game_use_case.dart](lib/application/use_cases/pause_game_use_case.dart), [resume_game_use_case.dart](lib/application/use_cases/resume_game_use_case.dart), [sync_progress_use_case.dart](lib/application/use_cases/sync_progress_use_case.dart), [tracing_use_case_decorator.dart](lib/infrastructure/aop/tracing_use_case_decorator.dart)
  - Implemented game variants (all 4): **Hexa Lines** ([lines_factory.dart](lib/domain/variants/hexa_lines/lines_factory.dart)), **Hexa Fit** ([fit_factory.dart](lib/domain/variants/hexa_fit/fit_factory.dart), 15 levels via [fit_level_catalog.dart](lib/domain/variants/hexa_fit/fit_level_catalog.dart) & [level_builder.dart](lib/domain/levels/level_builder.dart)), **Hexa Sort** ([sort_factory.dart](lib/domain/variants/hexa_sort/sort_factory.dart), 12 levels via [sort_level_catalog.dart](lib/domain/variants/hexa_sort/sort_level_catalog.dart)), and **Hexa Merge** ([merge_factory.dart](lib/domain/variants/hexa_merge/merge_factory.dart))
  - Layer 3/4 Infrastructure & API Adapters: [http_client_driver.dart](lib/infrastructure/network/http_client_driver.dart), [api_exception.dart](lib/infrastructure/network/api_exception.dart), [session_local_adapter.dart](lib/infrastructure/storage/session_local_adapter.dart), [shared_preferences_progress_adapter.dart](lib/infrastructure/storage/shared_preferences_progress_adapter.dart), [auth_api_adapter.dart](lib/infrastructure/api/auth_api_adapter.dart), [progress_sync_api_adapter.dart](lib/infrastructure/api/progress_sync_api_adapter.dart), [leaderboard_api_adapter.dart](lib/infrastructure/api/leaderboard_api_adapter.dart), [level_api_adapter.dart](lib/infrastructure/api/level_api_adapter.dart), [audio_player_adapter.dart](lib/infrastructure/audio/audio_player_adapter.dart), [audio_players_driver.dart](lib/infrastructure/audio/audio_players_driver.dart) (looping Synthwave BGM with smooth ease-in fade-in, `AndroidAudioFocus.none` SFX mixing so effects never interrupt music, & 14 SFX `.wav` assets in `assets/audio/`), [console_logger.dart](lib/infrastructure/logging/console_logger.dart)
  - Reusable Synthwave UI, Arcade Animations, Auth & Leaderboard: [main.dart](lib/main.dart), [title_screen.dart](lib/presentation/screens/title_screen.dart), [arcade_backdrop.dart](lib/presentation/widgets/arcade_backdrop.dart), [hex_board_widget.dart](lib/presentation/widgets/hex_board_widget.dart) (faceted tiles, directional slide & merge shockwaves, clear bursts), [game_dialogs.dart](lib/presentation/widgets/game_dialogs.dart) (`ArcadeBoardFrame`, tabular `GameHudChip`, `ArcadeCalloutOverlay`), [auth_view_model.dart](lib/presentation/viewmodels/auth_view_model.dart), [game_view_model.dart](lib/presentation/viewmodels/game_view_model.dart) (with post-match sync hooks), [auth_screen.dart](lib/presentation/screens/auth_screen.dart), [leaderboard_screen.dart](lib/presentation/screens/leaderboard_screen.dart), [hexa_lines_screen.dart](lib/presentation/screens/hexa_lines_screen.dart), [hexa_fit_levels_screen.dart](lib/presentation/screens/hexa_fit_levels_screen.dart), [hexa_fit_screen.dart](lib/presentation/screens/hexa_fit_screen.dart), [hexa_sort_levels_screen.dart](lib/presentation/screens/hexa_sort_levels_screen.dart), [hexa_sort_screen.dart](lib/presentation/screens/hexa_sort_screen.dart), [hexa_merge_screen.dart](lib/presentation/screens/hexa_merge_screen.dart)
  - Cloud Integration & Automated Android Releases: Default live Render API URL (`https://hexablock-backend-ugom.onrender.com`) in [providers.dart](lib/config/providers.dart), custom Synthwave Android/Web launcher icons and `HexaBlock` label ([AndroidManifest.xml](android/app/src/main/AndroidManifest.xml)), plus automated APK builds & GitHub Releases via [.github/workflows/release-apk.yml](.github/workflows/release-apk.yml) ([Latest Release](https://github.com/mela-fg/hexablock-frontend/releases/latest)).
- **Pending / Final Delivery:** Team license selection.

---

## Demo / Screenshots

Download the latest Android APK directly from [GitHub Releases](https://github.com/mela-fg/hexablock-frontend/releases/latest).

<p align="center">
  <img src="docs/screenshots/title_screen.jpg" alt="HexaBlock Suite Title Screen" width="240" />
</p>

| Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
|---|---|---|---|
| ![Hexa Lines](docs/screenshots/hexa_lines.jpg) | ![Hexa Fit](docs/screenshots/hexa_fit.jpg) | ![Hexa Sort](docs/screenshots/hexa_sort.jpg) | ![Hexa Merge](docs/screenshots/hexa_merge.jpg) |

---

## Architecture

HexaBlock Suite strictly follows **Clean Architecture** with an **inward-only dependency rule** (`Infrastructure -> Interface Adapters -> Application -> Domain`). Both Layer 1 (`lib/domain/`) and Layer 2 (`lib/application/`) are **100% pure Dart** with zero dependencies on Flutter, Riverpod, HTTP, or local storage.

![Clean Architecture Layers](docs/uml/rendered/07_clean_capas.svg)

### Layer Breakdown
1. **Layer 1 — Domain (`lib/domain/`):** Axial hex geometry, `HexBoard<TCell>`, `GameSession<TState>`, `GameEngine<TCell, TMove, TState>`, `CommandHistory`, `GameEventBus`, `IGameRules`, `IGameFactory`, `IScoringPolicy`, `IPieceSource`, `IProgressModel`, `IUndoPolicy`, and variant implementations.
2. **Layer 2 — Application (`lib/application/`):** Generic use cases implementing `IUseCase<TReq, TRes>` (`StartGameUseCase`, `ApplyMoveUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `SaveProgressUseCase`, `SyncProgressUseCase`, `GetLeaderboardUseCase`, `GetLevelUseCase`, `LoginUseCase`, `RegisterUserUseCase`) and output ports (`IProgressRepository`, `IProgressSyncGateway`, `ILevelRepository`, `ILeaderboardGateway`, `IAuthGateway`, `ISessionStore`, `IAudioService`).
3. **Layer 3 — Interface Adapters (`lib/presentation/` & adapters):** Riverpod `GameViewModel`, `GameInputMapper`, repository/API adapters, and SOLID-based AOP decorators (`TracingUseCaseDecorator`).
4. **Layer 4 — Frameworks & Infrastructure (`lib/infrastructure/` & `lib/config/`):** Flutter Material UI, Riverpod DI composition root, `HttpClientDriver`, `SharedPreferencesDriver`, and `AudioPlayersDriver`.

### UML Diagrams (Editable Sources + Rendered SVGs)

| Diagram | Source (`.mmd`) | Rendered SVG |
|---|---|---|
| Clean Architecture Layers | [07_clean_capas.mmd](docs/uml/07_clean_capas.mmd) | [07_clean_capas.svg](docs/uml/rendered/07_clean_capas.svg) |
| Unified Domain (Core + Variants + Events/Commands) | [00_dominio_unificado.mmd](docs/uml/00_dominio_unificado.mmd) | [00_dominio_unificado.svg](docs/uml/rendered/00_dominio_unificado.svg) |
| Domain Core (Geometry, Board, Engine) | [01_dominio_nucleo.mmd](docs/uml/01_dominio_nucleo.mmd) | [01_dominio_nucleo.svg](docs/uml/rendered/01_dominio_nucleo.svg) |
| Variants, Bounded Generics, Strategy & Factory | [02_dominio_variantes.mmd](docs/uml/02_dominio_variantes.mmd) | [02_dominio_variantes.svg](docs/uml/rendered/02_dominio_variantes.svg) |
| Events, Snapshots & Command History | [03_dominio_eventos.mmd](docs/uml/03_dominio_eventos.mmd) | [03_dominio_eventos.svg](docs/uml/rendered/03_dominio_eventos.svg) |
| Application Use Cases & Ports | [04_aplicacion.mmd](docs/uml/04_aplicacion.mmd) | [04_aplicacion.svg](docs/uml/rendered/04_aplicacion.svg) |
| Interface Adapters, AOP & Infrastructure | [05_adaptadores_infraestructura.mmd](docs/uml/05_adaptadores_infraestructura.mmd) | [05_adaptadores_infraestructura.svg](docs/uml/rendered/05_adaptadores_infraestructura.svg) |
| Engine Extensibility (4 Variants + 5th Proof) | [06_extensibilidad.mmd](docs/uml/06_extensibilidad.mmd) | [06_extensibilidad.svg](docs/uml/rendered/06_extensibilidad.svg) |

---

## Generic Engine & Bounded Generics

All four games run on the exact same core types (`HexBoard<TCell>`, `GameSession<TState>`, `GameEngine<TCell, TMove, TState>`, `IGameRules<TCell, TMove, TState>`, `IGameFactory<TCell, TMove, TState, TPiece>`, `IPieceSource<TPiece>`, `IScoringPolicy<TState>`, `IProgressModel<TState>`). **One generic engine does not mean Singleton**—each active game session receives its own `GameEngine` instance created by the variant's `IGameFactory`.

### Bounded Generic Constraints Justification
1. **`GameSession<TState extends Object>`** ([game_session.dart](lib/domain/engine/game_session.dart)): Enforces a non-nullable state type across all variants so `GameSession` never holds an uninitialized `null` state while remaining completely agnostic to variant state classes.
2. **`IMergeable<T>` & `MergeTile implements IMergeable<MergeTile>`** (scoped to Hexa Merge): Dart primitive `int` cannot implement domain interfaces, and forcing `IMergeable` onto `HexBoard<TCell>` or `GameEngine` would couple unrelated games (`Lines`, `Fit`, `Sort`) to merge semantics. Instead, `IMergeable<T>` is scoped exclusively to `MergeTile` and `MergeRules` while keeping `HexBoard<TCell>` and `GameEngine<TCell, TMove, TState>` variant-agnostic.

### Extensibility
See the full step-by-step guide (including how to add a 5th variant such as **Hexa Fill** without editing core files) in [docs/EXTENSIBILITY.md](docs/EXTENSIBILITY.md).

![Extensibility Diagram](docs/uml/rendered/06_extensibilidad.svg)

---

## Design Patterns (GoF)

| Category | Pattern | Purpose in HexaBlock Suite | Status & Location |
|---|---|---|---|
| **Creational** | **Abstract Factory** *(mandatory)* | Produces coherent variant families (`HexBoard`, `IPieceSource`, `IGameRules`, `IScoringPolicy`, `IProgressModel`, `IUndoPolicy`, initial state) | **Implemented** ([i_game_factory.dart](lib/domain/contracts/i_game_factory.dart), [lines_factory.dart](lib/domain/variants/hexa_lines/lines_factory.dart), [fit_factory.dart](lib/domain/variants/hexa_fit/fit_factory.dart), [sort_factory.dart](lib/domain/variants/hexa_sort/sort_factory.dart), [merge_factory.dart](lib/domain/variants/hexa_merge/merge_factory.dart)) |
| **Creational** | **Builder** | Assembles `LevelDefinition<TPiece>` step-by-step from JSON/YAML level configs | **Implemented** ([i_level_builder.dart](lib/domain/contracts/i_level_builder.dart), [level_builder.dart](lib/domain/levels/level_builder.dart), [level_definition.dart](lib/domain/levels/level_definition.dart)) |
| **Creational** | **Prototype** | Clones `HexBoard<TCell>`, `PolyHexPiece`, and `GameSession<TState>` into `GameSnapshot` for atomic moves, rotations, and undo/redo | **Implemented** ([game_snapshot.dart](lib/domain/engine/game_snapshot.dart), [poly_hex_piece.dart](lib/domain/pieces/poly_hex_piece.dart)) |
| **Structural** | **Adapter** | Wraps `SharedPreferences`, `http`, and `audioplayers`/level sources behind pure-Dart application ports | **Implemented** ([shared_preferences_progress_adapter.dart](lib/infrastructure/storage/shared_preferences_progress_adapter.dart), [session_local_adapter.dart](lib/infrastructure/storage/session_local_adapter.dart), [auth_api_adapter.dart](lib/infrastructure/api/auth_api_adapter.dart), [progress_sync_api_adapter.dart](lib/infrastructure/api/progress_sync_api_adapter.dart), [leaderboard_api_adapter.dart](lib/infrastructure/api/leaderboard_api_adapter.dart), [level_api_adapter.dart](lib/infrastructure/api/level_api_adapter.dart), [local_fit_level_repository.dart](lib/infrastructure/levels/local_fit_level_repository.dart), [local_sort_level_repository.dart](lib/infrastructure/levels/local_sort_level_repository.dart), [audio_player_adapter.dart](lib/infrastructure/audio/audio_player_adapter.dart), [in_memory_audio_service.dart](lib/infrastructure/audio/in_memory_audio_service.dart)) |
| **Structural** | **Decorator** | Applies SOLID-based AOP (tracing, timing, error handling) over `IUseCase<TReq, TRes>` without touching business logic | **Implemented** ([tracing_use_case_decorator.dart](lib/infrastructure/aop/tracing_use_case_decorator.dart)) |
| **Structural** | **Composite** | Models poly-hex pieces and closed level regions as compositions of `HexCoord` offsets | **Implemented** ([poly_hex_piece.dart](lib/domain/pieces/poly_hex_piece.dart), [board_shape.dart](lib/domain/geometry/board_shape.dart)) |
| **Behavioral** | **Strategy** *(mandatory)* | Swaps `IGameRules`, `IScoringPolicy`, `IPieceSource`, and `IUndoPolicy` without changing `GameEngine` | **Implemented** ([game_engine.dart](lib/domain/engine/game_engine.dart), [i_game_rules.dart](lib/domain/contracts/i_game_rules.dart)) |
| **Behavioral** | **Command** | Encapsulates moves as `MoveCommand` inside `CommandHistory` for unified undo/redo | **Implemented** ([move_command.dart](lib/domain/commands/move_command.dart), [command_history.dart](lib/domain/commands/command_history.dart)) |
| **Behavioral** | **Observer** | Publishes domain events (`lineCleared`, `stackMerged`, `tileMerged`, `gameOver`) via `IGameEventPublisher` | **Implemented** ([game_event_bus.dart](lib/domain/events/game_event_bus.dart)) |
| **Behavioral** | **State** | Models explicit session lifecycle transitions (`playing`, `paused`, `won`, `lost`) | **Implemented** ([game_status.dart](lib/domain/engine/game_status.dart), [game_session.dart](lib/domain/engine/game_session.dart)) |

```dart
// State Pattern (implemented in lib/domain/engine/game_session.dart)
final class GameSession<TState extends Object> {
  const GameSession.start(TState initialState)
      : state = initialState,
        status = GameStatus.playing;

  GameSession<TState> updateState(TState nextState) {
    _ensurePlaying();
    return GameSession<TState>._(nextState, status);
  }
}
```

---

## SOLID Principles

1. **Single Responsibility Principle (SRP):** Geometry math lives solely in [hex_geometry.dart](lib/domain/geometry/hex_geometry.dart), cell storage in [hex_board.dart](lib/domain/board/hex_board.dart), and session transitions in [game_session.dart](lib/domain/engine/game_session.dart).
   ```dart
   // HexBoard delegates all axial math to HexGeometry instead of mixing geometry and storage.
   List<HexCoord> getAxisLine(HexCoord coord, HexAxis axis) =>
       HexGeometry.axisLine(shape, coord, axis);
   ```
2. **Open/Closed Principle (OCP):** `GameEngine<TCell, TMove, TState>` orchestrates turns against `IGameRules<TCell, TMove, TState>`. New variants (e.g., `Hexa Fill`) extend the system by implementing `IGameRules` and `IGameFactory` without editing `GameEngine`.
3. **Liskov Substitution Principle (LSP):** Any `IGameRules` implementation (`LinesRules`, `FitRules`, `SortRules`, `MergeRules`) and any `IUndoPolicy` (`NoUndoPolicy`, `SingleStepUndoPolicy`, `UnlimitedUndoPolicy`) is substitutable at runtime without `switch (gameId)` checks in the engine.
4. **Interface Segregation Principle (ISP):** Variant-optional capabilities are split into `ITimed`, `IRandomSeeded`, `IMergeable<T>`, and narrow Layer 2 ports (`IProgressRepository`, `IProgressSyncGateway`, `ILevelRepository`, `ILeaderboardGateway`, `IAuthGateway`) while `IUndoPolicy` Strategy governs undo depth per variant.
5. **Dependency Inversion Principle (DIP):** Use cases in Layer 2 depend exclusively on pure-Dart ports (`IProgressRepository`, `ILevelRepository`, `IAuthGateway`), while HTTP/storage adapters in Layer 3/4 implement those ports inward.

---

## Aspect-Oriented Programming (AOP)

Cross-cutting concerns (execution tracing, latency profiling, centralized error handling) are implemented **without external AOP libraries** using the **SOLID Decorator Pattern** over `IUseCase<TRequest, TResponse>`:

```dart
// Layer 3 AOP decorator wrapping any generic use case across all 4 variants
// Implemented in lib/infrastructure/aop/tracing_use_case_decorator.dart
final class TracingUseCaseDecorator<TRequest, TResponse>
    implements IUseCase<TRequest, TResponse> {
  TracingUseCaseDecorator({
    required IUseCase<TRequest, TResponse> inner,
    required ILogger logger,
  })  : _inner = inner,
        _logger = logger;

  final IUseCase<TRequest, TResponse> _inner;
  final ILogger _logger;

  @override
  Future<TResponse> execute(TRequest request) async {
    final name = _inner.runtimeType.toString();
    final watch = Stopwatch()..start();
    _logger.info('Starting $name');
    try {
      final result = await _inner.execute(request);
      watch.stop();
      _logger.info('Completed $name in ${watch.elapsedMilliseconds}ms');
      return result;
    } catch (error) {
      watch.stop();
      _logger.error('Failed $name after ${watch.elapsedMilliseconds}ms', error);
      rethrow;
    }
  }
}
```

Because `ApplyMoveUseCase`, `UndoMoveUseCase`, and `StartGameUseCase` are generic across all variants, a single decorator instruments all four games uniformly.

---

## Getting Started

### Prerequisites
- Flutter SDK `3.44.x` / Dart `3.12+`
- Android Studio / Android SDK (or Chrome for rapid UI preview)

### Installation & Local Run
Both `android/` and `web/` platform targets are tracked in the repository. By default, the client connects to the live Render backend (`https://hexablock-backend-ugom.onrender.com`), and you can override it with `--dart-define=HEXABLOCK_API_BASE_URL=...`:

```bash
# Fetch dependencies
flutter pub get

# Static analysis
flutter analyze

# Run on Chrome or connected Android device (uses live Render backend by default)
flutter run -d chrome

# Or point to a local backend instance
flutter run -d chrome --dart-define=HEXABLOCK_API_BASE_URL=http://localhost:3000

# Build a release Android APK locally (or download prebuilt APKs from GitHub Releases)
flutter build apk --release
```

Prebuilt signed-debug release APKs (`HexaBlock-v<version>.apk`) are automatically published on every merge to `main` and `v*` tag via [.github/workflows/release-apk.yml](.github/workflows/release-apk.yml) at [GitHub Releases](https://github.com/mela-fg/hexablock-frontend/releases/latest).

---

## Registration and Session Compatibility (FR-054)

The Synthwave account screen asks for a username only in registration mode.
After trimming, enter 3 to 20 ASCII letters, digits, or underscores. The client
lowercases the accepted value before sending `email`, `password` and `username`
to `POST /auth/register`. Login sends only email and password to `POST /auth/login`.
Both endpoints return `userId`, `email`, `username` and `accessToken` inside `data`.

The frontend localizes invalid requests (HTTP 400) and conflicts (HTTP 409) in
English and Spanish. New sessions store the server-provided username. Existing
sessions without it retain their authentication token and UUID. Signing in
again stores the username. Home and the account card show the username, Account for a legacy
session, and Guest mode for an unauthenticated player. The leaderboard shows
the username from each ranking entry and retains the player ID only for identity.
Guest mode and logout retain their existing behavior.

## Running Tests

All tests follow **Given-When-Then**, the `[SUT]ApiTest` + **Object Mother** pattern, and the naming convention `should_[expected_result]_when_[condition]`:

```bash
flutter test
```

- Verified test suites (`158` passing tests across 18 suites):
  - Geometry & board: [hex_geometry_test.dart](test/domain/hex_geometry_test.dart), [hex_board_test.dart](test/domain/hex_board_test.dart)
  - Generic engine, snapshots, sessions & commands: [game_session_test.dart](test/domain/engine/game_session_test.dart), [game_snapshot_test.dart](test/domain/engine/game_snapshot_test.dart), [move_result_test.dart](test/domain/engine/move_result_test.dart), [game_engine_test.dart](test/domain/engine/game_engine_test.dart), [command_history_test.dart](test/domain/commands/command_history_test.dart)
  - Application use cases & AOP: [use_cases_and_aop_test.dart](test/application/use_cases_and_aop_test.dart), [use_cases_gwt_test.dart](test/application/use_cases_gwt_test.dart), [remote_use_cases_test.dart](test/application/remote_use_cases_test.dart)
  - Variants: [hexa_lines_test.dart](test/domain/variants/hexa_lines/hexa_lines_test.dart), [hexa_fit_test.dart](test/domain/variants/hexa_fit/hexa_fit_test.dart), [hexa_sort_test.dart](test/domain/variants/hexa_sort/hexa_sort_test.dart), [hexa_merge_test.dart](test/domain/variants/hexa_merge/hexa_merge_test.dart)
  - Infrastructure adapters & UI/layout: [http_and_session_adapters_test.dart](test/infrastructure/http_and_session_adapters_test.dart), [audio_player_adapter_test.dart](test/infrastructure/audio_player_adapter_test.dart), [hex_layout_math_test.dart](test/widget/hex_layout_math_test.dart), [app_ui_test.dart](test/widget/app_ui_test.dart)

---

## AI Usage Documentation

Generative AI usage (tools, models, prompts, team modifications, and critical evaluation) is transparently documented in [AI_USAGE.md](AI_USAGE.md) at the root of this repository.

---

## Contributing

1. Branch from `main` using short, focused feature branches (`feat/...`, `fix/...`, `docs/...`).
2. Write commit messages in **English** following [Conventional Commits](https://www.conventionalcommits.org):
   - `feat(engine): add generic HexBoard with axial coordinates`
   - `feat(hexa-sort): implement cascade transfer rule`
   - `fix(hexa-merge): correct slide direction on north-west axis`
   - `test(engine): add unit tests for GameEngine with fake cell type`
   - `docs(readme): add extensibility guide`
3. Before opening a Pull Request, ensure `flutter analyze` and `flutter test` pass cleanly, keep UML diagrams aligned with contract changes, and never commit secrets or credentials.

---

## License

Pending team decision (MIT License recommended once confirmed by all team members).

# HexaBlock Suite — Flutter Mobile Client

[![Flutter CI](https://github.com/mela-fg/hexablock-frontend/actions/workflows/ci.yml/badge.svg)](https://github.com/mela-fg/hexablock-frontend/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.44.x-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.12+-0175C2?logo=dart)
![Tests](https://img.shields.io/badge/Unit%20Tests-19%20passing-brightgreen)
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

### Current Implementation Status (2026-12-01)
- **Implemented & Verified (`19/19` passing unit tests):**
  - Axial hex geometry: [hex_coord.dart](lib/domain/geometry/hex_coord.dart), [hex_geometry.dart](lib/domain/geometry/hex_geometry.dart), [hex_axis.dart](lib/domain/geometry/hex_axis.dart), [hex_direction.dart](lib/domain/geometry/hex_direction.dart), [board_shape.dart](lib/domain/geometry/board_shape.dart)
  - Generic board: [cell.dart](lib/domain/board/cell.dart), [hex_board.dart](lib/domain/board/hex_board.dart)
  - Session lifecycle: [game_status.dart](lib/domain/engine/game_status.dart), [game_session.dart](lib/domain/engine/game_session.dart)
  - Provisional 4-game launcher shell: [main.dart](lib/main.dart)
- **Planned / Next Sprints:** `GameEngine<TCell, TMove, TState>`, `HexBoard.clone()`, `CommandHistory`, rules & UI for the four variants, audio, i18n (`en` / `es`), and backend integration.

---

## Demo / Screenshots

> Provisional launcher verified on Chrome; Android playable builds and gameplay captures will replace the placeholders below as each variant is completed.

| Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
|---|---|---|---|
| *Pending playable UI* | *Pending playable UI* | *Pending playable UI* | *Pending playable UI* |

---

## Architecture

HexaBlock Suite strictly follows **Clean Architecture** with an **inward-only dependency rule** (`Infrastructure -> Interface Adapters -> Application -> Domain`). Both Layer 1 (`lib/domain/`) and Layer 2 (`lib/application/`) are **100% pure Dart** with zero dependencies on Flutter, Riverpod, HTTP, or local storage.

![Clean Architecture Layers](docs/uml/rendered/07_clean_capas.svg)

### Layer Breakdown
1. **Layer 1 — Domain (`lib/domain/`):** Axial hex geometry, `HexBoard<TCell>`, `GameSession<TState>`, `GameEngine<TCell, TMove, TState>`, `CommandHistory`, `IGameRules`, `IGameFactory`, `IScoringPolicy`, `IPieceSource`, `IProgressModel`, `IUndoPolicy`, and variant implementations.
2. **Layer 2 — Application (`lib/application/`):** Generic use cases implementing `IUseCase<TReq, TRes>` (`StartGameUseCase`, `ApplyMoveUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `SaveProgressUseCase`, `SyncProgressUseCase`, `GetLeaderboardUseCase`, `GetLevelUseCase`, `LoginUseCase`, `RegisterUserUseCase`) and output ports (`IProgressRepository`, `IProgressSyncGateway`, `ILevelRepository`, `ILeaderboardGateway`, `IAuthGateway`, `ISessionStore`, `IAudioService`).
3. **Layer 3 — Interface Adapters (`lib/presentation/` & adapters):** Riverpod `GameViewModel`, `GameInputMapper`, repository/API adapters, `GameEventBus`, and SOLID-based AOP decorators (`TracingUseCaseDecorator`).
4. **Layer 4 — Frameworks & Infrastructure (`lib/infrastructure/` & `lib/config/`):** Flutter Material UI, Riverpod DI composition root, `HttpClientDriver`, `SharedPreferencesDriver`, and `AudioPlayersDriver`.

### UML Diagrams (Editable Sources + Rendered SVGs)

| Diagram | Source (`.mmd`) | Rendered SVG |
|---|---|---|
| Clean Architecture Layers | [07_clean_capas.mmd](docs/uml/07_clean_capas.mmd) | [07_clean_capas.svg](docs/uml/rendered/07_clean_capas.svg) |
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
| **Creational** | **Abstract Factory** *(mandatory)* | Produces coherent variant families (`HexBoard`, `IPieceSource`, `IGameRules`, `IScoringPolicy`, `IProgressModel`, `IUndoPolicy`, initial state) | Planned (`IGameFactory`, [02_dominio_variantes.mmd](docs/uml/02_dominio_variantes.mmd)) |
| **Creational** | **Builder** | Assembles `LevelDefinition<TPiece>` step-by-step from JSON/YAML level configs | Planned (`LevelBuilder<TPiece>`, [02_dominio_variantes.mmd](docs/uml/02_dominio_variantes.mmd)) |
| **Creational** | **Prototype** | Clones `HexBoard<TCell>` and `GameSession<TState>` into `GameSnapshot` for atomic moves, previews, and undo/redo | Planned (`GameSnapshot`, [03_dominio_eventos.mmd](docs/uml/03_dominio_eventos.mmd)) |
| **Structural** | **Adapter** | Wraps `SharedPreferences`, `http`, and audio drivers behind pure-Dart application ports | Planned ([05_adaptadores_infraestructura.mmd](docs/uml/05_adaptadores_infraestructura.mmd)) |
| **Structural** | **Decorator** | Applies SOLID-based AOP (tracing, timing, error handling) over `IUseCase<TReq, TRes>` without touching business logic | Planned (`TracingUseCaseDecorator`, [05_adaptadores_infraestructura.mmd](docs/uml/05_adaptadores_infraestructura.mmd)) |
| **Structural** | **Composite** | Models poly-hex pieces and closed level regions as compositions of `HexCoord` offsets | Planned (`PolyHexPiece`, `BoardShape`, [board_shape.dart](lib/domain/geometry/board_shape.dart)) |
| **Behavioral** | **Strategy** *(mandatory)* | Swaps `IGameRules`, `IScoringPolicy`, `IPieceSource`, and `IUndoPolicy` without changing `GameEngine` | Planned ([01_dominio_nucleo.mmd](docs/uml/01_dominio_nucleo.mmd)) |
| **Behavioral** | **Command** | Encapsulates moves as `MoveCommand` inside `CommandHistory` for unified undo/redo | Planned ([03_dominio_eventos.mmd](docs/uml/03_dominio_eventos.mmd)) |
| **Behavioral** | **Observer** | Publishes domain events (`lineCleared`, `stackMerged`, `tileMerged`, `gameOver`) via `IGameEventPublisher` | Planned ([03_dominio_eventos.mmd](docs/uml/03_dominio_eventos.mmd)) |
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
4. **Interface Segregation Principle (ISP):** Variant-optional capabilities are split into `IUndoable`, `ITimed`, and `IRandomSeeded` instead of forcing `Hexa Lines` to implement undo or `Hexa Fit` to depend on RNG seeds.
5. **Dependency Inversion Principle (DIP):** Use cases in Layer 2 depend exclusively on pure-Dart ports (`IProgressRepository`, `ILevelRepository`, `IAuthGateway`), while HTTP/storage adapters in Layer 3/4 implement those ports inward.

---

## Aspect-Oriented Programming (AOP)

Cross-cutting concerns (execution tracing, latency profiling, centralized error handling) are implemented **without external AOP libraries** using the **SOLID Decorator Pattern** over `IUseCase<TRequest, TResponse>`:

```dart
// Planned Layer 3 decorator wrapping any generic use case across all 4 variants
final class TracingUseCaseDecorator<TRequest, TResponse>
    implements IUseCase<TRequest, TResponse> {
  const TracingUseCaseDecorator(this._inner, this._logger);
  final IUseCase<TRequest, TResponse> _inner;
  final ILogger _logger;

  @override
  Future<TResponse> execute(TRequest request) async {
    final watch = Stopwatch()..start();
    _logger.info('Executing ${_inner.runtimeType}');
    try {
      return await _inner.execute(request);
    } finally {
      watch.stop();
      _logger.info('Finished ${_inner.runtimeType} in ${watch.elapsedMilliseconds}ms');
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
This repository keeps platform build folders (`android/`, `ios/`, `web/`) out of the starter template until generated locally:

```bash
# Generate platform folders if not present (do NOT overwrite lib/main.dart or pubspec.yaml)
flutter create --project-name hexablock_frontend .

# Fetch dependencies
flutter pub get

# Static analysis
flutter analyze

# Run on Chrome (provisional preview) or Android device/emulator
flutter run -d chrome
```

---

## Running Tests

All tests follow the **AAA (`Arrange / Act / Assert`)** pattern and the naming convention `should_[expected_result]_when_[condition]`:

```bash
flutter test
```

- Verified test suites: [hex_geometry_test.dart](test/domain/hex_geometry_test.dart), [hex_board_test.dart](test/domain/hex_board_test.dart), and [game_session_test.dart](test/domain/engine/game_session_test.dart) (`19` unit tests).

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

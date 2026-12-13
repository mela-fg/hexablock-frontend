---
name: add-game-variant
description: >-
  Use this skill when implementing a new hexagonal puzzle variant (Hexa Fit,
  Hexa Sort, or a 5th variant such as Hexa Fill) on top of the shared generic
  engine in `hexablock-frontend`.
---

# Add Game Variant (OCP Runbook)

Follow `docs/EXTENSIBILITY.md` and `docs/uml/06_extensibilidad.mmd` — **zero edits to `HexBoard<TCell>`, `HexGeometry`, `GameSession<TState>`, `GameEngine`, or `CommandHistory`**:

1. **Verify Specs:**
   - Read the variant's `FR`s in `docs/specs/requirements_catalog.md`, its canonical binding row in `docs/specs/entity_model.md`, and `UC-002` / `UC-003` / `UC-004`.
2. **Create Variant Domain Package (`lib/domain/variants/<variant>/`):**
   - Define `TCell`, `TMove`, immutable `TState` (implementing `ITimed` only if timed), `IPieceSource<TPiece>`, `IGameRules<TCell, TMove, TState>`, `IScoringPolicy<TState>`, `IProgressModel<TState>`, and `IGameFactory<TCell, TMove, TState, TPiece>`.
   - Pass optional `IRandomSeeded? rng` into both `createBoard` and `createPieceSource` for deterministic testing (`NFR-005`).
   - Select the appropriate `IUndoPolicy` (`NoUndoPolicy`, `SingleStepUndoPolicy`, or `UnlimitedUndoPolicy`) inside `createUndoPolicy()`.
3. **Wire Composition Root & Reusable UI:**
   - Register the variant's `StateNotifierProvider` in `lib/config/providers.dart` injecting `useCaseDecoratorProvider`.
   - Build the screen reusing `HexBoardWidget<TCell>`, `GameViewModel`, `AppPalette`, and `AppStrings` (`en`/`es`), and enable its card in `HomeScreen`.
4. **Add Isolated GWT Tests & Sync Docs:**
   - Write Given-When-Then + `[SUT]ApiTest` + Object Mother tests in `test/domain/variants/<variant>/` and widget tests in `test/widget/`.
   - Use the `sync-spec` skill to flip the variant's status from `Planned` to `Implemented` in `requirements_catalog.md`, `entity_model.md`, `00`/`02`/`06` UMLs + SVGs, and `README.md`.

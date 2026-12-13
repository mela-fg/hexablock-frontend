---
trigger: glob
globs:
  - "lib/domain/**"
description: Pure-Dart domain invariants for geometry, generic engine, bounded generics, and variants.
---
# Domain Layer Rules (`lib/domain/**`)

1. **Pure Dart Only:** Zero imports from `flutter`, `riverpod`, `http`, `shared_preferences`, or outer layers (`lib/application/`, `lib/presentation/`, `lib/infrastructure/`).
2. **Single Generic Engine (No Singleton):** Never duplicate `HexBoard<TCell>`, `HexGeometry`, `GameSession<TState>`, or `GameEngine<TCell, TMove, TState>` per variant. Instantiate per session via `IGameFactory`.
3. **Scoped Bounded Generics (`C-008`):** Keep `GameSession<TState extends Object>` globally; scope `IMergeable<T>` strictly to `MergeTile` and `TileMerger<TCell extends IMergeable<TCell>>`.
4. **Atomic Turns & Determinism:** Clone `HexBoard<TCell>` before mutating inside `GameEngine.processMove`; inject `IRandomSeeded` into both `IGameFactory.createBoard` and `createPieceSource`.
5. **Canonical Contracts:** `PlacePieceMove` references `PieceId` (never raw `PolyHexPiece`); undo is governed exclusively by `IUndoPolicy` (never reintroduce `IUndoable`); `PlayerProgress.merge()` must remain monotonic.

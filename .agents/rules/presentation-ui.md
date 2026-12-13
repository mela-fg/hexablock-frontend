---
trigger: glob
globs:
  - "lib/presentation/**"
description: Shared UI, MVVM, Synthwave theme, localization, and DIP/AOP rules for Flutter presentation code.
---
# Presentation Layer Rules (`lib/presentation/**`)

1. **No Infrastructure Imports:** Never import `lib/infrastructure/` directly. Wrap per-session use cases via the Layer 2 `UseCaseDecorator` typedef injected from `lib/config/providers.dart`.
2. **Use-Case Boundary:** Route all state mutations and persistence reads/writes through Layer 2 `IUseCase` implementations (`StartGameUseCase`, `ApplyMoveUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `PauseGameUseCase`, `ResumeGameUseCase`, `GetProgressUseCase`, `SaveProgressUseCase`) — never bypass Layer 2 to call repositories directly.
3. **Shared Board & ViewModel (`C-009`):** All playable screens must reuse `HexBoardWidget<TCell>` and `GameViewModel<TCell, TMove, TState, TPiece>` rather than duplicating custom painters or state notifiers.
4. **Visual Identity & i18n (`C-010`, `NFR-009`):** Use centralized color tokens from `AppPalette` / `AppTheme.darkSynthwave()` and bilingual strings (`en` / `es`) from `AppStrings`.

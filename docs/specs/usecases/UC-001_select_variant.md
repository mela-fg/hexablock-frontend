# UC-001 — Select Game Variant

- **ID:** `UC-001`
- **Linked Requirements:** `FR-001`, `FR-002`, `NFR-009`, `C-009`, `C-010`
- **Primary Entities:** `HomeScreen`, `AppStrings`, `AppPalette`, `IGameFactory`
- **Actor:** Player

## Preconditions
- The Flutter application (`HexaBlockApp`) is launched with an active `ProviderScope` and `AppTheme.darkSynthwave()`.

## Main Success Flow
1. The system renders `HomeScreen` displaying cards for all four variants (`hexa-lines`, `hexa-fit`, `hexa-sort`, `hexa-merge`) with localized titles/descriptions from `AppStrings` and variant accent colors from `AppPalette.variantAccent(gameId)`.
2. The player taps an enabled variant card (**Hexa Lines**, **Hexa Fit**, **Hexa Sort**, or **Hexa Merge**).
3. The system validates the selection through `SelectVariantUseCase` and navigates to the corresponding playable screen (`HexaLinesScreen`, `HexaFitLevelsScreen`, `HexaSortLevelsScreen`, or `HexaMergeScreen`), triggering `UC-002` (`StartGameUseCase`) via its Riverpod `GameViewModel` provider.

## Alternative Flows
- **A1 (Planned / Disabled Variant):** If a future or feature-flagged variant in the catalog has `enabled: false`, its card is disabled with the localized "Coming soon" badge and `SelectVariantUseCase` throws `StateError`.
- **A2 (Open Settings):** From the app bar, the player may open `SettingsScreen` to switch `AppLanguage` (`en` / `es`) or toggle audio mute (`FR-042`, `FR-043`).

## Error Handling
- None (pure client navigation and localization state).

## Postconditions
- The selected variant's screen is active and bound to a dedicated per-session `GameViewModel<TCell, TMove, TState, TPiece>`.

## Business Rules
- All four variants must be visible from the home launcher (`FR-001`).
- UI styling must use `AppPalette` / `AppTheme.darkSynthwave()` (`C-010`).

## Verification Criteria
- `test/widget/app_ui_test.dart` & `test/application/use_cases_gwt_test.dart`: Home screen renders all four enabled variant cards, navigates to Hexa Lines, Hexa Fit, Hexa Sort, and Hexa Merge, and switches language live.

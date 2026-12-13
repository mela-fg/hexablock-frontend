---
trigger: glob
globs:
  - "test/**"
description: Testing standards for unit, integration, and widget tests in hexablock-frontend.
---
# Testing Rules (`test/**`)

1. **Given-When-Then:** Structure every new or updated test with explicit `// Given`, `// When`, and `// Then` sections.
2. **Test API Pattern:** Encapsulate all test logic in a `[SUT]ApiTest` builder with `given_*`, `when_*`, and `then_*` methods. Keep `test(...)` bodies declarative with zero raw setup/assertion logic.
3. **Object Mother:** Centralize fixture and test-double creation in Object Mother classes (e.g., `test/application/mothers/`).
4. **Naming Convention:** Every test name must match `should_[expected_result]_when_[condition]`.
5. **Determinism & Isolation:** Use injected `IRandomSeeded` / `SeededRandom` for any random behavior and test `GameEngine` with fake cell types to prove variant independence.

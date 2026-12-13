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
6. **Unit Test Definition (Khorikov):** Every unit test must be "an automated test that verifies a unit of behavior, runs quickly, and does so in isolation from shared dependencies." Test observable behavior (not individual methods or implementation details), keep suites fast, and replace shared dependencies (HTTP backend, `SharedPreferences`, audio driver, filesystem, global/static state) with in-memory fakes or `mocktail` test doubles. Tests touching real shared dependencies are integration tests and must be classified as such.

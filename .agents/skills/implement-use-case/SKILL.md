---
name: implement-use-case
description: >-
  Use this skill when implementing or updating a frontend feature or use case
  from `docs/specs/usecases/UC-###.md` in `hexablock-frontend`.
---

# Implement Frontend Use Case (`UC-###`)

Follow the Spec-Driven cycle **Specify → Plan → Test → Implement → Verify**:

1. **Read the SSOT First:**
   - Read `docs/specs/usecases/UC-###.md`, `docs/specs/entity_model.md`, and all linked `FR-###` / `NFR-###` / `C-###` entries in `docs/specs/requirements_catalog.md`.
   - If the spec is ambiguous or incomplete, pause and propose a spec adjustment before writing code.
2. **Audit Existing Code & Tests:**
   - Check `lib/application/use_cases/`, `lib/domain/`, `lib/presentation/`, and `test/` for existing classes, ports, and tests tied to this `UC-###`.
3. **Draft an Implementation Plan:**
   - Map every Main Success Flow, Alternative Flow, Error Handling case, and Business Rule in `UC-###.md` to target files and test cases. Wait for human approval on non-trivial changes.
4. **Write Given-When-Then Tests First:**
   - Create or extend `[SUT]ApiTest` (`given_*`, `when_*`, `then_*`) and Object Mother fixtures covering preconditions, postconditions, and error paths.
   - Name every test `should_[expected_result]_when_[condition]`.
5. **Implement Minimal Compliant Code:**
   - Keep `lib/domain/` and `lib/application/` 100% pure Dart.
   - Never import `lib/infrastructure/` from `lib/presentation/`; use `UseCaseDecorator` from `lib/config/providers.dart`.
6. **Verify & Report Coverage:**
   - Run `flutter analyze` and `flutter test` (zero warnings, all tests passing).
   - Report a coverage summary mapping each flow/rule in `UC-###.md` to its passing test(s).

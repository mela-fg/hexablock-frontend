---
name: sync-spec
description: >-
  Use this skill when changing requirements, domain contracts, UML diagrams, or
  behavior in `hexablock-frontend` to enforce spec-first synchronization without
  blind regeneration.
---

# Sync Specification, UML, Code & Tests (`hexablock-frontend`)

Apply the **Golden Rule of Spec-Driven Maintenance**: update the specification first, then synchronize UML, code, and tests.

1. **Update SSOT Specs First (`docs/specs/`):**
   - Update `docs/specs/requirements_catalog.md` (`FR`/`NFR`/`C`, `Status`, `Traceability`).
   - Update `docs/specs/entity_model.md` if any entity, invariant, or variant binding changed.
   - Update the affected `docs/specs/usecases/UC-###.md` contract(s).
2. **Sync UML Diagrams & Rendered SVGs (`docs/uml/`):**
   - Update affected `.mmd` sources (`00`–`07`), preserving inline `style` formatting and dashed borders for planned classes.
   - Re-render modified `.svg` files in `docs/uml/rendered/` using Mermaid CLI (`mmdc`) and verify each SVG parses as valid XML.
3. **Synchronize Code & Tests Incrementally:**
   - Apply targeted edits to `lib/` and `test/` so behavior matches the updated `UC-###.md` without regenerating unrelated modules.
4. **Log Significant Changes & Verify:**
   - Append a concise entry to root `AI_USAGE.md` for significant architecture/spec/code tasks.
   - Run `flutter analyze` and `flutter test` and verify zero layer-boundary violations.

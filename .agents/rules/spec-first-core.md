---
trigger: always_on
description: Inviolable Spec-First, traceability, dependency, and truthfulness rules for hexablock-frontend.
---
# Core Spec-First Rules (`hexablock-frontend`)

1. **Spec-First:** Before implementing or modifying any feature, read the matching `docs/specs/usecases/UC-###.md`, `docs/specs/entity_model.md`, and `docs/specs/requirements_catalog.md`.
2. **Traceability:** Reference the `UC-###` / `FR-###` ID in test comments and commit bodies.
3. **Zero Invented Dependencies:** Only import packages declared in `pubspec.yaml`; never install or import unlisted packages without explicit approval.
4. **Clean Architecture Inward Rule:** `lib/domain/` and `lib/application/` must remain 100% pure Dart. `lib/presentation/` must never import `lib/infrastructure/`.
5. **Ambiguity Gate:** If a requirement or UC contract is ambiguous or conflicts with code, pause and propose a spec update before editing code.
6. **Truthfulness:** Never report UML-only or planned classes as implemented; keep `docs/uml/*.mmd`, `docs/uml/rendered/*.svg`, and `AI_USAGE.md` in sync with contract changes.

# Prompt 03: Implement Local DB

Use `skills/local-db-designer/SKILL.md`.

## Read First

- `docs/data-schema.md`
- `docs/sync-policy.md`
- `docs/trust-score-policy.md`

## Task

Implement local-first storage for SurvivalInfo using Hive.

## Files Expected

- `lib/data/models/survival_info.dart`
- `lib/data/models/sos_request.dart`
- `lib/data/models/resource_info.dart`
- `lib/data/models/danger_info.dart`
- `lib/data/models/shelter_info.dart`
- `lib/data/local/hive_boxes.dart`
- `lib/data/local/local_survival_store.dart`
- `lib/data/repositories/survival_repository.dart`

## Tests

- Save/read SOS
- Save/read WATER resource
- Update status to DEPLETED
- Verify JSON field names match docs

## Guardrails

- No server
- No Firebase
- No schema field renaming

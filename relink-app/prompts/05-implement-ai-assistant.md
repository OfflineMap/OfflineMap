# Prompt 05: Implement AI Assistant

Use `skills/ai-rule-engine-builder/SKILL.md`.

## Read First

- `docs/ai-rule-policy.md`
- `docs/feature-spec.md`
- `docs/data-schema.md`

## Task

Implement Dart rule-based AI analysis and assistant recommendation.

## Files Expected

- `lib/services/ai_rule_service.dart`
- `lib/services/guide_service.dart`
- `lib/data/repositories/assistant_repository.dart`
- `lib/features/sos/`
- `lib/features/assistant/`

## Requirements

- Classify WATER, FOOD, MEDICINE, DANGER, SHELTER, SOS.
- Detect vulnerable keywords.
- Parse simple people count patterns.
- Compute urgency.
- Recommend nearby local survival info for detected needs.
- Provide guide text from docs.

## Tests

- `물이 부족합니다` -> WATER.
- `3명이 고립되어 있고 물이 부족합니다` -> peopleCount 3, needs include WATER/SOS.
- injury + water + vulnerable -> CRITICAL.

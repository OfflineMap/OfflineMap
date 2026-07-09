# Prompt 04: Implement Offline Map

Use `skills/offline-map-builder/SKILL.md`.

## Read First

- `docs/architecture.md`
- `docs/data-schema.md`
- `docs/feature-spec.md`

## Task

Implement asset-based offline survival map.

## Files Expected

- `lib/features/map/`
- `lib/core/widgets/`
- `assets/maps/demo_map.png`
- `pubspec.yaml` asset registration

## Requirements

- Use `Image.asset`, not online map SDKs.
- Tap location converts to x/y relative coordinates.
- Show pins for SOS, WATER, FOOD, MEDICINE, DANGER, SHELTER.
- Gray out DEPLETED and FALSE_INFO.
- Add detail sheet with status update actions.

## Tests

- x/y conversion stays in 0.0 to 1.0.
- New info appears as a pin.
- DEPLETED item appears gray.

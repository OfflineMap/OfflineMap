# Prompt 06: Implement Nearby

Use `skills/nearby-connections-integrator/SKILL.md`.

## Read First

- `docs/nearby-policy.md`
- `docs/payload-spec.md`
- `docs/security-policy.md`

## Task

Implement Nearby discovery, advertising, 1:1 connection, and hello payload transfer.

## Files Expected

- `lib/core/permissions/`
- `lib/services/nearby_service.dart`
- `lib/data/repositories/nearby_repository.dart`
- `lib/features/nearby/`
- `android/app/src/main/AndroidManifest.xml`

## Requirements

- Request Android permissions safely.
- Show discover/advertise state.
- Show endpoint list.
- Connect to selected endpoint.
- Send and receive hello payload.

## Tests

- Permission denied state.
- Discover/advertise with two Android devices.
- Hello payload received.
- Connection failure does not crash.

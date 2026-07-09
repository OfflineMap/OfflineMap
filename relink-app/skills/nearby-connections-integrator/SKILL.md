---
name: nearby-connections-integrator
description: Use when implementing RE:LINK Nearby Connections discovery, advertising, Android permissions, hello payload tests, or SyncPayload JSON transfer in Flutter.
---

# Nearby Connections Integrator

## Read First

1. `docs/nearby-policy.md`
2. `docs/payload-spec.md`
3. `docs/sync-policy.md`
4. `docs/security-policy.md`

## Constraints

- Use `nearby_connections` as the first Flutter package candidate.
- Target Android MVP only.
- Implement 1:1 connection before any multi-device mesh idea.
- Start with hello payload before SyncPayload JSON.
- Do not send photos, videos, or large binary files.
- Do not add a server, Firebase, REST API, or login flow.

## Implementation Order

1. Add Android permissions and runtime permission checks.
2. Add Nearby service wrapper in `lib/services/nearby_service.dart`.
3. Add repository API in `lib/data/repositories/nearby_repository.dart`.
4. Add Nearby screen under `lib/features/nearby/`.
5. Verify discover/advertise start and stop.
6. Send and receive hello payload.
7. Send and receive SyncPayload JSON.
8. Forward decoded payloads to `SyncManager`.

## Test Requirements

- Test permission denied UI state manually.
- Test hello payload on two physical Android devices.
- Test invalid JSON handling without crash.
- Test successful SyncPayload decode and merge.

## Fallback

If Nearby fails during a demo, document and expose QR or manual fixture sync as a fallback. Keep fallback clearly secondary.

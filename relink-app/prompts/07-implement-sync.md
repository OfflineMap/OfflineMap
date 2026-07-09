# Prompt 07: Implement Sync

Use `skills/sync-merge-policy/SKILL.md`.

## Read First

- `docs/payload-spec.md`
- `docs/sync-policy.md`
- `docs/trust-score-policy.md`
- `docs/data-schema.md`

## Task

Implement SyncPayload JSON encode/decode and local merge behavior.

## Files Expected

- `lib/data/models/sync_payload.dart`
- `lib/data/sync/payload_codec.dart`
- `lib/data/sync/merge_policy.dart`
- `lib/data/sync/sync_manager.dart`
- Nearby integration updates

## Requirements

- Encode local items into SyncPayload.
- Decode incoming SyncPayload safely.
- Add new incoming items.
- Replace existing items only when incoming updatedAt is newer.
- Preserve conservative status on ties.
- Update trustScore according to policy.

## Tests

- Encode/decode round trip.
- Invalid JSON does not crash.
- New id is added.
- Newer incoming item wins.
- Older incoming item loses.
- STATUS_UPDATE changes local status.

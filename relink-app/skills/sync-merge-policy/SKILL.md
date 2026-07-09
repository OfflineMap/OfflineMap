---
name: sync-merge-policy
description: Use when implementing RE:LINK SyncPayload encoding, decoding, incoming item merge behavior, trust-score updates, conflict handling, or status synchronization.
---

# Sync Merge Policy

## Read First

1. `docs/payload-spec.md`
2. `docs/sync-policy.md`
3. `docs/trust-score-policy.md`
4. `docs/data-schema.md`

## Constraints

- Do not delete local data from remote payloads in MVP.
- Use `id` as the merge key.
- Prefer newer `updatedAt`.
- Preserve conservative status information during ties.
- Recompute or clamp trustScore after merge.

## Implementation Order

1. Implement `SyncPayload` model encode/decode.
2. Implement `PayloadCodec` with invalid JSON handling.
3. Implement `MergePolicy` with tests.
4. Implement `SyncManager` that reads local data, builds payloads, decodes incoming payloads, and persists merged results.
5. Wire `SyncManager` to Nearby service.

## Tie Priority

When `updatedAt` is equal:

1. FALSE_INFO
2. DEPLETED
3. NEEDS_CHECK
4. AVAILABLE
5. RESOLVED

Use higher verificationCount and lower trustScore when conflict remains.

## Test Requirements

- New incoming id is added.
- Newer incoming updatedAt replaces existing item.
- Older incoming updatedAt does not replace existing item.
- DEPLETED item renders as gray through map data.
- Invalid JSON does not crash.

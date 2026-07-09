# Sync Test Plan

## Unit Test Targets

- `SyncPayload` encode/decode
- `PayloadCodec`
- `MergePolicy`
- `TrustScoreService`
- `SyncManager`

## Test Cases

### Encode/decode round trip

Given one WATER item in a FULL_SYNC payload, when encoded and decoded, all required fields remain unchanged.

Expected:
- `payloadId` preserved
- `payloadType=FULL_SYNC`
- item id/type/title/status preserved

### Invalid JSON

Given malformed JSON, when decode is called, app returns a failure result instead of throwing into UI.

Expected:
- no crash
- error is logged or represented

### New id

Given local store has no item with incoming id, incoming item is saved.

Expected:
- local item count increases
- saved item id equals incoming id

### Newer updatedAt

Given local and incoming items share id, and incoming updatedAt is newer, incoming item replaces local item.

Expected:
- title/description/status reflect incoming item
- trustScore is clamped 0..100

### Older updatedAt

Given local and incoming items share id, and incoming updatedAt is older, local item remains.

Expected:
- local updatedAt is unchanged
- local status is unchanged

### Same updatedAt status tie

Given same id and same updatedAt but incoming status is DEPLETED, conservative status is preserved.

Expected:
- merged status is DEPLETED
- item is eligible for gray map rendering

### Status update

Given a STATUS_UPDATE payload with DEPLETED, local item status updates and trustScore decreases.

Expected:
- status is DEPLETED
- updatedAt changes
- trustScore decreases

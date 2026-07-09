---
name: local-db-designer
description: Use when implementing RE:LINK Hive local persistence, SurvivalInfo models, repositories, local stores, or local-first data access in Flutter.
---

# Local DB Designer

## Read First

1. `docs/data-schema.md`
2. `docs/sync-policy.md`
3. `docs/trust-score-policy.md`
4. `docs/security-policy.md`

## Constraints

- Use local device storage only.
- Use Hive as the MVP local DB candidate.
- Do not add Firebase, SQLite server sync, REST APIs, or login.
- Keep schema field names aligned with `docs/data-schema.md`.
- Prefer JSON map storage first; add Hive adapters only when model shape is stable.

## Boxes

- `survival_infos`: key is `SurvivalInfo.id`, value is item JSON.
- `app_meta`: sourceDeviceId and local settings.
- Optional later: `sync_conflicts`.

## Repository Contract

Expose app-level methods through `SurvivalRepository`:

- `watchAll()`
- `getById(String id)`
- `save(SurvivalInfo item)`
- `updateStatus(String id, SurvivalStatus status)`
- `mergeIncoming(List<SurvivalInfo> items)`

## Test Requirements

- Save and read SOS.
- Save and read WATER resource.
- Update status to DEPLETED.
- Ensure schema field names match payload spec.

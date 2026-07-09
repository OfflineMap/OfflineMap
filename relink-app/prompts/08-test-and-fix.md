# Prompt 08: Test and Fix

You are validating the RE:LINK Android MVP implementation.

## Read First

- `tests/checklist.md`
- `tests/nearby-test-plan.md`
- `tests/sync-test-plan.md`
- `tests/demo-acceptance.md`

## Task

Run automated and manual checks, then fix failures within MVP scope.

## Commands

```bash
cd relink_app
flutter analyze
flutter test
flutter run
```

## Manual Tests

- SOS creation and local save
- Map pin registration
- AI WATER classification
- Status update to DEPLETED
- SyncPayload encode/decode
- Nearby hello payload on two devices
- Nearby JSON payload or fallback fixture

## Output Required

- Passing command results
- Manual checklist results
- Remaining known limitations
- Files changed to fix issues

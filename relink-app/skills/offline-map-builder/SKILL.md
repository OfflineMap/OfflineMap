---
name: offline-map-builder
description: Use when implementing RE:LINK offline map screens, asset map rendering, x/y coordinate selection, survival info pins, or status-based map display in Flutter.
---

# Offline Map Builder

## Read First

1. `docs/architecture.md`
2. `docs/data-schema.md`
3. `docs/feature-spec.md`
4. `docs/trust-score-policy.md`

## Constraints

- Do not use Google Map, Kakao Map, Naver Map, or any online map API.
- Use asset images and Flutter widgets.
- Store map positions as relative `x` and `y` values from 0.0 to 1.0.
- Render `DEPLETED` and `FALSE_INFO` pins in gray.
- Allow demo location selection by tapping the map.

## Implementation Order

1. Register `assets/maps/demo_map.png` in `pubspec.yaml`.
2. Render the image with stable aspect ratio.
3. Convert tap position to relative x/y.
4. Save survival info through `SurvivalRepository`.
5. Render pins from local DB data.
6. Add pin detail sheet with status update actions.

## Pin Display

- SOS: urgent color and clear label
- WATER: blue
- FOOD: green
- MEDICINE: red
- DANGER: warning color
- SHELTER: safe place color
- DEPLETED/FALSE_INFO: gray regardless of type

## Test Requirements

- Tap near image corners and verify x/y stay within 0.0 to 1.0.
- Add WATER info and verify a pin appears.
- Update WATER to DEPLETED and verify gray display.

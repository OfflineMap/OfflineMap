---
name: ai-rule-engine-builder
description: Use when implementing RE:LINK Dart rule-based AI analysis, SOS classification, need extraction, urgency scoring, people count parsing, or survival guide recommendations.
---

# AI Rule Engine Builder

## Read First

1. `docs/ai-rule-policy.md`
2. `docs/feature-spec.md`
3. `docs/data-schema.md`
4. `docs/demo-scenario.md`

## Constraints

- Do not call OpenAI, Gemini, Claude, or any external AI API.
- Implement deterministic Dart rules.
- Let users edit analysis results where practical.
- Keep output values aligned with enum strings in `docs/data-schema.md`.

## Required Rules

- `물`, `식수`, `목마름`, `탈수` -> WATER
- `밥`, `식량`, `음식`, `배고픔` -> FOOD
- `약`, `응급`, `상처`, `다침`, `피`, `골절` -> MEDICINE
- `불`, `연기`, `붕괴`, `위험`, `무너짐` -> DANGER
- `대피`, `안전`, `쉴 곳` -> SHELTER
- `노인`, `할머니`, `아이`, `임산부` -> vulnerable=true
- `고립`, `갇힘`, `구조` -> SOS

## Urgency

- injury + water need + vulnerable -> CRITICAL
- injury or isolated -> HIGH
- water or food need -> MEDIUM
- otherwise -> LOW

## Test Requirements

- `물이 부족합니다` returns WATER.
- `3명이 고립되어 있고 물이 부족합니다` returns peopleCount 3 and SOS/WATER needs.
- injury + water + vulnerable returns CRITICAL.
- WATER guide includes movement minimization and shade advice.

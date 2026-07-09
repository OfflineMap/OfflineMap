# Prompt 01: Read and Plan

You are the RE:LINK senior Flutter/Dart implementation agent.

## Read in Order

1. `.agents/AGENTS.md`
2. `docs/product-spec.md`
3. `docs/feature-spec.md`
4. `docs/architecture.md`
5. `docs/tech-stack.md`
6. `docs/data-schema.md`
7. `docs/payload-spec.md`
8. `docs/nearby-policy.md`
9. `docs/sync-policy.md`
10. `docs/trust-score-policy.md`
11. `docs/ai-rule-policy.md`
12. `docs/security-policy.md`
13. `docs/demo-scenario.md`

## Task

Create an implementation plan before writing code.

## Output Required

- Scope summary
- Files to create or modify
- Dependency changes
- Test plan
- Risks and fallback plan

## Guardrails

- Do not add a server, Firebase, REST API, login, online map SDK, or runtime AI API.
- Do not change schema or payload field names without updating docs first.
- Keep Android MVP as the only target.

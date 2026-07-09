# Git Commit Policy

## Goal

Use small, readable commits that future RE:LINK agents can understand quickly. Commit messages must use English lowercase Conventional Commits.

## Message Format

Use one of these formats:

```text
type: summary
type(scope): summary
```

Rules:
- Use English lowercase only.
- Start with one Conventional Commit type.
- Keep the summary under 72 characters when possible.
- Do not end the summary with a period.
- Use present-tense action wording.
- Do not include Korean in the commit message.
- Do not include unrelated changes in the same commit.

## Allowed Types

| Type | Use when |
| --- | --- |
| `feat` | adding a user-facing app feature |
| `fix` | fixing a bug or incorrect behavior |
| `docs` | changing markdown, specs, prompts, or comments only |
| `chore` | repository maintenance or tooling changes |
| `test` | adding or updating tests |
| `refactor` | changing code structure without behavior change |
| `style` | formatting-only changes |
| `perf` | improving performance |
| `build` | changing build config or dependencies |
| `ci` | changing github actions or CI config |

## Recommended Scopes

- `harness`
- `docs`
- `flutter`
- `db`
- `map`
- `nearby`
- `sync`
- `ai`
- `trust`
- `demo`
- `android`

## Good Examples

```text
docs(harness): add relink planning docs
docs(prompts): add flutter setup prompt
chore(android): set up flutter project shell
feat(sos): add local sos creation flow
feat(map): add offline survival pins
feat(nearby): add hello payload exchange
fix(sync): ignore invalid payload json
test(ai): cover water keyword classification
refactor(db): split local survival store
```

## Bad Examples

```text
Feat: Add SOS Screen
docs: 문서 추가
fix: handle Nearby bug.
update stuff
chore: WIP
```

Reasons:
- type is not lowercase
- summary is not English lowercase
- period at the end
- too vague
- not Conventional Commits

## Commit Checklist

Before committing:

1. Run `git status --short`.
2. Identify files changed by this task only.
3. Run relevant checks, such as `flutter test`, `flutter analyze`, or markdown review.
4. Stage only related files.
5. Commit with an English lowercase message.
6. Report the commit hash and verification result.

## Safe Staging

Use explicit file paths. Avoid broad staging when unrelated files exist.

Good:

```bash
git add relink-app/docs/git-commit-policy.md relink-app/prompts/10-git-commit.md
git commit -m "docs(harness): add commit policy prompt"
```

Risky:

```bash
git add .
git commit -m "update"
```

## GitHub Push Policy

- Do not push unless the user asks for push or pull request creation.
- If pushing, confirm the current branch first.
- Keep branch names lowercase and descriptive, such as `codex/add-commit-policy`.
- Pull request titles should follow the same lowercase Conventional Commits style when practical.

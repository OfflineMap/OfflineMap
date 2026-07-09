# Prompt 10: Git Commit

You are preparing a RE:LINK git commit.

## Read First

- `.agents/AGENTS.md`
- `docs/git-commit-policy.md`

## Task

Review the current git changes, stage only the files that belong to the completed task, and create a Conventional Commits message in English lowercase.

## Required Checks

Run:

```bash
git status --short
```

Then inspect changed files that will be committed. If unrelated user or IDE changes exist, do not stage them.

## Message Format

Use:

```text
type: summary
type(scope): summary
```

Examples:

```text
docs(harness): add commit policy prompt
feat(sos): add local sos creation flow
fix(sync): ignore invalid payload json
chore(android): set up flutter project shell
```

## Rules

- Commit message must be English lowercase.
- Use one of `feat`, `fix`, `docs`, `chore`, `test`, `refactor`, `style`, `perf`, `build`, or `ci`.
- Do not use Korean in the commit message.
- Do not use vague messages such as `update`, `wip`, or `changes`.
- Do not stage unrelated files.
- Do not push unless the user explicitly asks.

## Output Required

- Files staged
- Verification run
- Commit message used
- Commit hash
- Any files intentionally left unstaged

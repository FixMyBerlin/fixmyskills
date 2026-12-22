---
name: clean-commits
description: >-
  Run bun run check, fix failures, then commit in logical, squashed commits with user-facing English
  messages. Use for "finish work", "clean commits", "saubere commits", "committe" or "commits
  aufräumen".
user-invocable: true
---

# Clean commits

Run in the project root, or in each changed monorepo package (`app/`, `processing/`, etc.).

## Workflow

1. Verify: read `scripts.check` in `package.json`, run `bun run check`, fix the root cause, and rerun until green. `lint`/`format` may rewrite files.
2. Group the changes into commits (see "Commit groups"); lint/format changes go into the commit of the change they touch.
3. Write one commit message per group using the format below.
4. **Default: commit.** Run the commit path below unless the user clearly did not want a commit.
5. **Draft only when no-commit intent is clear.** Show the message and stop; do not run `git commit`.

No-commit intent includes: explicit deferral ("don't commit", "draft only", "message only", "what would the commit be"), check/fix-only asks ("run check", "fix lint", "fix CI" with no wrap-up), review or question-only turns, or the user saying they will commit themselves.

When intent is ambiguous, prefer committing — especially after implementing changes or when the user invoked clean-commits to wrap up. When another skill calls clean-commits with a stricter commit rule (e.g. user-changelog: commit only on request), that rule wins.

Commit path: `git status`, `git diff`, and `git log -5` in parallel; then per group stage its files or hunks only and `git commit` via HEREDOC; `git status` to verify. Report the commits as one line each.

## Commit groups

A commit holds one change: what a reader would sum up in one `<Topic>: <Desc>` line. It holds everything that change needs: code, tests, docs, migrations, config.

- Several unrelated changes in the tree → one commit each. When one file holds parts of two changes, stage only one change's hunks: write that part of `git diff` to a patch and run `git apply --cached` on it (`git add -p` is interactive).
- Desc needs an "and" between two unrelated outcomes → split. A commit that breaks the build or makes no sense without the next one → merge the two.
- Unpushed fixups ("fix typo", review follow-ups, a correction to an earlier unpushed commit) go into the commit they fix: `git commit --fixup <sha>`, then `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash <base>`. Pushed commits stay as they are.

Safety: no push unless asked. No `--no-verify`. No amend of pushed commits, except the lint/format amend below. Do not stage secrets, or dirty files this session did not touch unless the user asked to commit everything.

Already committed and verify only fixed lint/format: when the changes are purely lint/format and clearly belong to HEAD, `git commit --amend --no-edit` (if HEAD was already pushed, say that the push now needs `--force-with-lease`; do not push). Otherwise ask.

E2E is not in `check`. For UI/routes/auth changes, also run `bun run e2e` (or `check-full` when defined). See skill `playwright-skill`.

Script names: skill `tech-stack` → `references/package-json-scripts.md`.

## Commit message

```
<Topic>: <Desc>

- <user-facing outcome bullet>
Ping https://github.com/org/repo/pull/123
```

- **Topic:** scope (`Map`, `Auth`, `Processing`, `Dev`, etc.). FMC internal-only changes (deps, CI, tooling) use **`Dev`**.
- **Desc:** imperative outcome, not filenames.
- **Body:** bullets of what users/operators see, do, or get after this lands. Include why when the conversation established it. Stay at outcome level; do not list files, symbols, refactors, or diff steps. Bodies feed skill `user-changelog`, so they must be readable without the patch.
- **Ping:** if user cited a PR/issue, add one `Ping <full-url>` line per item.

Example:

```
Region map: clamp initial viewport to bounds

- Users: map fits selected region on load instead of generic Germany view (confusing deep links)
- Preserve explicit zoom in URL so shared links do not jump
Ping https://github.com/FixMyBerlin/tilda-geo/issues/5678
```

Internal-only (no user-visible change): maintainer bullets ok; omit user bullets when none apply.

## Related

skill `close-worktree` (land worktree → develop; calls this skill if dirty) | skill `unslop-code` (post-LLM cleanup; calls this skill per phase commit) | skill `playwright-skill` | skill `tech-stack` | skill `review-dependabot` | skill `user-changelog`

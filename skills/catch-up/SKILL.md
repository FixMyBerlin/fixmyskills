---
name: catch-up
description: >-
  Bring an old worktree session up to date and explain where it stands: rebase, check the idea
  still fits, commit state, open decisions, next step. Use for "catch up", "rebase", "wie ist der
  Stand", "worum geht es hier", "erklär mir den Stand" or "was sind die nächsten Schritte".
user-invocable: true
argument-hint: '[develop|main]'
metadata:
  credits: 'catch-up and modernize from t3dotgg/tstack'
---

# Catch up

Get the user back into an old session with little reading. Bring the branch onto the current base,
check that the work still fits, and end with a short report: what it is, where it stands, what is
open, what comes next. The report ends the skill. Landing is skill `wrap-up`.

Allowed: fast-forwarding the local base from origin, a local rebase of unpushed commits. Not allowed
without a yes: a push, a force push, rewriting pushed commits, rewriting commits for tidiness.

## Step 1: Context

```bash
git branch --show-current
git status
git stash list
git worktree list
```

- **Stop** on detached HEAD, when the current branch is the base, or when `git status` says a
  rebase, merge or cherry-pick is in progress.
- **Base:** the one the user named; else `develop` if `develop` exists locally or on origin; else
  `main`. Use the local base branch, because `wrap-up` lands on it.
- **Update the base** from origin first, fast-forward only. No `origin` remote or the fetch fails:
  use the local base as is and say so in the report.
  - `git fetch origin <base>`.
  - Base checked out in a worktree (path from `git worktree list`) and clean:
    `git -C <base-checkout> merge --ff-only origin/<base>`.
  - Base not checked out anywhere: `git fetch origin <base>:<base>`.
  - Base checkout dirty or not a fast-forward: leave it and say so in the report.
- **Note:**
  - the pre-rebase head SHA (`git rev-parse HEAD`),
  - the upstream (`git rev-parse --abbrev-ref @{upstream}`),
  - an open PR (`gh pr list --head <branch> --state open`),
  - behind / ahead: `git rev-list --left-right --count <base>...HEAD` (first number behind, second
    ahead).

Shortcuts:

- Ahead 0 and a clean tree: nothing to catch up. Report that and stop.
- Behind 0: the verdict is UPDATE. Skip Steps 2 and 3.

Read what the branch is for: this chat, its plan file, `git log <base>..HEAD`, a linked issue.

## Step 2: Does the idea still fit

A clean rebase does not prove the work still belongs. Read what landed on the base since the branch
started, limited to the files the branch touches:

```bash
git log --oneline HEAD..<base>
git diff --name-only -z <base>...HEAD | xargs -0 git -C "$(git rev-parse --show-toplevel)" diff --stat HEAD...<base> --
```

Check:

- Did the base already solve or replace the problem?
- Did APIs, types, schemas or file locations the branch relies on change?
- Was code the branch touches deleted, moved or simplified?
- Would landing it bring back old behaviour or add a second way to do the same thing?

Decide one:

- **UPDATE:** goal and shape still fit. Go to Step 3.
- **REWORK:** the goal holds, but a mechanical rebase would keep a design the base moved away from.
  Skip the rebase. Name the smallest rewrite in the report.
- **DROP:** the base solved or obsoleted it. Skip the rebase. Name the evidence (commit, file) in
  the report. Cleaning up is skill `wrap-up` or the user's call.

Pick REWORK or DROP only on clear evidence. When in doubt, UPDATE.

## Step 3: Rebase

Only on UPDATE, and only when the branch is behind.

- **Pushed commits** are an upstream other than `origin/<base>`, or an open PR. A branch created
  from `origin/<base>` tracks `origin/<base>` and is not pushed. Rebasing pushed commits rewrites
  them: ask first. On "no": skip the rebase, say so in the report, continue with Step 4.
- Rebase with `git rebase --autostash <base>`. When the autostash does not re-apply, name the stash
  in the report.
- A conflict that shows the design clash from Step 2: run `git rebase --abort` and switch to
  REWORK.
- Compare before and after. Each commit should carry the same change; name any that changed
  meaning:

  ```bash
  git range-diff <base> <pre-rebase-sha> HEAD
  ```

## Step 4: Checks

On UPDATE run the checks for the touched area (`bun run check` or the repo's equivalent), after the
rebase if there was one. Name what fails. Otherwise the report says "checks not run".

## Step 5: Commit state

Judge `<base>..HEAD` against the commit-group and message rules of skill `clean-commits`.

Also name uncommitted changes and stashes of this branch (`WIP on <branch>:`). Report only. Tidy
with `clean-commits` only when the user says so.

## Step 6: Open decisions

Collect what is not settled:

- Questions to the user in this chat that got no answer.
- Steps that were promised but not done, or done but not checked.
- Choices the work left open between options.
- `TODO`, `FIXME` or `???` lines the branch adds:

  ```bash
  git diff -U0 <base>...HEAD | grep -E '^\+\+\+ |^\+.*(TODO|FIXME|\?\?\?)'
  ```

  Report only the hits, each with its file header. Ignore `+++` lines with no hit below them.

Then check the decisions this session already weighed between options (method, threshold, data
source, model, a hard-to-reverse design). Is each one written down?

- A `CLAUDE.md` (root or a module's) names skill `decision-log`: compare with the `docs/decisions/`
  folder that line names. Recommend recording each missing one with that skill.
- No `decision-log`: recommend recording them where the project keeps decisions. When several such
  decisions came up, recommend setting up `decision-log`.

## Step 7: Report

Plain words, readable in 15 seconds.

```markdown
**UPDATE / REWORK / DROP:** <one sentence why>

**What this is:** <the problem and why it matters, one sentence>

**Where it stands:** <what is built; rebase result (N commits onto `<base>` at `<sha>`); checks>

**Commits:** <clean / what to tidy>

**Open decisions:**

- <decision, with your recommendation>
- <decision not yet recorded: record it with skill `decision-log` (or where the project keeps them)>

**Next step:** <one concrete action, recommendation first>
```

When open decisions block the next step, ask them with an ask-question call after the report.

## Related

skill `wrap-up` (land and close) | skill `clean-commits` (tidy commits) | skill `decision-log`
(record decisions)

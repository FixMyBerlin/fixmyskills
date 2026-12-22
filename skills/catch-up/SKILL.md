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

Get the user back into an old session with little reading: bring the branch onto the current base,
check that the work still fits, and say in a short report what it is, where it stands, what is
open and what comes next. The report ends the skill; landing is skill `wrap-up`.

A catch-up allows a local rebase of unpushed commits. It does not allow a push, a force push,
rewriting pushed commits, or rewriting commits for tidiness without a yes.

## Step 1: Context

In parallel:

```bash
git branch --show-current
git status -sb
git log --oneline --decorate -1
git stash list
```

- **Base:** the one the user named; else `develop` if it exists; else `main`. Use the local base
  branch, as `wrap-up` lands on it. When `origin/<base>` is ahead of it and the base checkout is
  clean, fast-forward it first: `git -C <base-checkout> merge --ff-only origin/<base>` after
  `git fetch origin <base>`.
- Note the pre-rebase head SHA, the base SHA (`<base-before>`), the upstream (`@{upstream}`), an open PR
  (`gh pr list --head <branch> --state open`), and `git rev-list --left-right --count
  <base>...HEAD` (behind / ahead).
- Stop on detached HEAD, when the current branch is the base, or during a rebase, merge or
  cherry-pick.

Read what the branch is for: this chat, its plan file, the commit messages
(`git log <base>..HEAD`), a linked issue.

## Step 2: Does the idea still fit

A clean rebase does not prove the work still belongs. Read what landed on the base since the branch
started:

```bash
git log --oneline HEAD..<base>
git diff --stat $(git merge-base HEAD <base>) <base> -- $(git diff --name-only <base>...HEAD)
```

Check:

- Did the base already solve or replace the problem?
- Did APIs, types, schemas or file locations the branch relies on change?
- Was code the branch touches deleted, moved or simplified?
- Would landing it bring back old behaviour or add a second way to do the same thing?

Decide one:

- **UPDATE:** goal and shape still fit → Step 3.
- **REWORK:** the goal holds, but a mechanical rebase would keep a design the base moved away
  from. Skip the rebase; name the smallest rewrite in the report.
- **DROP:** the base solved or obsoleted it. Skip the rebase; name the evidence (commit, file) in
  the report. Cleaning up is skill `wrap-up` or the user's call.

Pick REWORK or DROP only on clear evidence; when in doubt, UPDATE.

## Step 3: Rebase

Only on UPDATE, and only when the branch is behind.

- **Pushed commits** (an upstream, or an open PR): rebasing rewrites them. Ask first.
- Dirty tree: `git rebase --autostash <base>`; otherwise `git rebase <base>`.
- Resolve conflicts so the branch keeps its intent and the base's newer rules. A conflict that
  shows the design clash from Step 2 → `git rebase --abort` and switch to REWORK.
- Then compare: `git range-diff <base-before>...<pre-rebase-sha> <base>...HEAD` should show the same
  changes; name anything that changed meaning.
- Run the checks for the touched area (`bun run check`, or the repo's equivalent) and name what
  fails.

## Step 4: Commit state

Judge `<base>..HEAD` against the rules of skill `clean-commits`: one commit per change, no unrelated
changes in one commit, fixups folded in, messages that give the intent. Also name uncommitted
changes and stashes of this branch. Report only; tidy with `clean-commits` when the user says so.

## Step 5: Open decisions

Collect what is not settled:

- Questions to the user in this chat that got no answer.
- Steps that were promised but not done, or done but not checked.
- `TODO`, `FIXME` or open questions the branch adds (`git diff <base>...HEAD | grep '^+' | grep -E
'TODO|FIXME|\?\?\?'`).
- Choices the work left open between options.

Then check which decisions this session already weighed between options (method, threshold, data
source, model, a hard-to-reverse design) and whether each is written down. When the project's
`CLAUDE.md` names skill `decision-log`, compare with `docs/decisions/` and recommend recording
each missing one with that skill. Without it, recommend where the project keeps decisions, or
setting up `decision-log` when several such decisions came up.

## Step 6: Report

Plain words, readable in 15 seconds; no commit-by-commit play-by-play:

```markdown
**UPDATE / REWORK / DROP:** <one sentence why>

**What this is:** <the problem and why it matters, one sentence>
**Where it stands:** <what is built, rebase result (N commits onto `<base>` at `<sha>`), checks>
**Commits:** <clean / what to tidy>
**Open decisions:**

- <decision, with your recommendation>
  **Next step:** <one concrete action, recommendation first>
```

When open decisions block the next step, ask them with an ask-question call after the report.

## Related

skill `wrap-up` (land and close) | skill `clean-commits` (tidy commits) | skill `decision-log`

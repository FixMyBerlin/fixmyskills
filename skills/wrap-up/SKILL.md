---
name: wrap-up
description: >-
  Wrap up a Claude Code session: settle the chat, clean commits, review, docs, issue, land a
  worktree on develop or main, clean up, archive. Use for "wrap up", "close worktree", "bring das
  auf develop", "land/merge on develop", "räum den worktree auf" or "schließ die Session".
user-invocable: true
argument-hint: '[develop|main] [deploy] [review focus]'
---

# Wrap up

Close a Claude Code desktop session. Two modes, set in Step 1:

- **Land:** the session works on a feature branch in a linked worktree. The skill lands it by
  rebase and fast-forward on the base branch, then removes branch and worktree.
- **Close only:** the session works in the primary checkout, or on the base branch itself. Nothing
  is landed; the skill settles, commits, reviews, documents, optionally pushes, cleans up and
  archives. Steps marked _(land)_ are skipped.

Work that should land through a pull request does not use this skill.

Rules for every step:

- Each step decides whether it applies. Skip what does not, and name each skipped step in the
  summary in a few words.
- Use `git -C <path>` instead of `cd` between worktrees.
- No push unless the user asked for it.
- On a stop condition, stop and say why.

## Checklist

```
- [ ] Step 1: Context
- [ ] Step 2: Chat settled
- [ ] Step 3: Questions up front
- [ ] Step 4: Commits (skill clean-commits)
- [ ] Step 5: Review
- [ ] Step 6: Docs
- [ ] Step 7: Land on the base branch
- [ ] Step 8: Push and watch Actions (only on request)
- [ ] Step 9: Issue and PR (only what Step 3 approved)
- [ ] Step 10: Runtime, branch, folders
- [ ] Step 11: Summary, then archive
```

## Step 1: Context

Run in parallel:

```bash
git rev-parse --path-format=absolute --show-toplevel --git-dir --git-common-dir
git branch --show-current
git status
git worktree list
git stash list
```

- **Base branch:** the one the user named; else `develop` if `git show-ref --verify -q refs/heads/develop` succeeds; else `main`.
- **Stop** on detached HEAD, or when the first lines of `git status` say a rebase, merge or
  cherry-pick is in progress.
- **Mode:**
  - **Land:** a linked worktree (`--git-dir` differs from `--git-common-dir`) on a branch other
    than the base. The base checkout is the path in `git worktree list` that has the base checked
    out; none → stop.
  - **Close only:** the primary checkout (`--git-dir` equals `--git-common-dir`), or the current
    branch is the base. On a feature branch in the primary checkout, do not land; name the branch
    in the summary and say landing needs a worktree session or the user's own merge.
- **Nothing to do in git:** the tree is clean and there are no unpushed commits
  (`<base>..HEAD` in Land mode, `@{upstream}..HEAD` in Close only mode). Still run Steps 2 and 3,
  then skip Steps 4 to 9.
- For Step 3, note whether the branch is pushed (`git ls-remote --heads origin <branch>` prints a
  line) and an open PR (`gh pr list --head <branch> --state open`).

## Step 2: Chat settled

Read back over this session. Look for:

- questions to the user that got no answer,
- steps you said you would verify and did not,
- follow-ups you promised,
- side sessions still working (`list_sessions` with `linked: true`).

Anything open → stop. List it and ask whether to finish it first or close anyway.

## Step 3: Questions up front

The user should not have to come back halfway through the close. Collect every decision the close
needs. Ask them in one ask-question call with at most four questions; merge or drop the least
important. A dropped question takes the safe default: no GitHub write, keep the remote branch, keep
the stash, keep the volume, do not archive. Name each in the summary. Nothing to decide → skip this
step.

- **Pushed branch** _(land)_: landing rewrites its pushed commits. Offer: "land anyway, delete the remote
  branch", "land anyway, keep it", or stop. Deleting the remote branch while the PR stays open makes
  GitHub close the PR. Delete it only once the base is pushed; else keep it and report.
- **Open PR** for the branch: offer to close it after landing with a comment that it landed by
  rebase, or to leave it.
- **Issue:** look for a related issue:
  - `Ping` lines and issue links in commits and chat, and the branch name;
  - `gh issue list --search "<topic>"` in this repo and in `FixMyBerlin/private-issues`.

  Read a found issue with `gh issue view <n> --comments`. Its body or a recent comment already gives
  the current status → nothing to write. Otherwise offer a status comment (give its gist) or none.
  No issue → offer to create one in `FixMyBerlin/private-issues`, or none.

- **Push and watch:** ask only when the user has not said yet and `.github/workflows` has workflows
  that run on a push to the base.
- **Stashes of this branch:** stashes are repo-wide. Attribute each by its `WIP on <branch>:` or
  `On <branch>:` prefix and `git stash show --stat`. Offer: commit the contents, drop, or keep (stashes
  survive the worktree removal; name it in the summary).
- **Leftovers whose fate is unclear:** untracked files (see Step 7), and a Docker volume that may
  hold unique data (see `references/runtime-cleanup.md`, steps 1 to 3).
- **Archive:** the user did not type `/wrap-up` and did not ask to archive → ask whether to archive
  the session at the end.

Never write to GitHub without a yes from this step or from the user's request.

## Step 4: Commits

Run skill `clean-commits`. It commits a dirty tree and tidies unpushed commits (groups, fixups,
messages).

On a pushed branch, use `origin/<branch>` as the autosquash base (in Close only mode: `@{upstream}`), so pushed commits stay as they
are.

Then go on. Do not stop for the user to read the commits; Step 5 reviews them.

## Step 5: Review

Find the last review in this chat (a `/code-review` run or a review subagent) and what it covered.
Review only what came after it. No earlier review → review `<base>..HEAD` (Close only mode: the
session's own commits).

Step 4 may have squashed reviewed commits. Match them by content with `git range-diff`, not by SHA.

Skip when nothing new came in or the change is trivial (copy, a config line, docs only), and say so.
The user may also say whether to review and what to focus on.

- Pick reviewer model and effort from the "Code review" section of `~/.claude/rules/model-policy.md`.
- Default: `/code-review medium`. `high` for algorithms, data processing, geometry, auth or
  migrations.
- Pass the user's focus in words.
- Fix confirmed findings. Fold the fixes into their commits with `clean-commits`.
- Name the findings you left unfixed.

## Step 6: Docs

Check `<base>..HEAD` against the repo's docs:

- **Decision** this session weighed between options (algorithm, threshold, data source, design):
  record it with skill `decision-log` when the project's `CLAUDE.md` names that skill. Otherwise
  record it where the project keeps decisions.
- **Hand-kept `CHANGELOG`:** add the entry. Leave generated changelogs (skill `user-changelog`) as
  they are.
- **README and docs** that describe the changed behaviour: check they are still true. They state the
  current decision and its reason, not its history.

Commit doc changes with `clean-commits`.

## Step 7: Land on the base branch _(land)_

**Untracked files.** List them with `git status --porcelain --ignored`. It collapses directories;
look into those that may hold notes or plans (`ls <dir>`).

- Copy what is worth keeping (plan or note `.md` files the user still wants) into the base checkout
  at the same path.
- Plans under `~/.claude/plans/` need no copy.
- Never copy env files, secrets, worktree-only stack config, `node_modules`, builds or caches.

**Land in this order:**

1. Only when Step 8 will push: bring in the remote.

   ```bash
   git fetch origin <base>
   git -C <base-checkout> merge --ff-only origin/<base>
   ```

2. Rebase onto the local base.

   ```bash
   git rebase <base>
   ```

3. Fast-forward the base in its own checkout.

   ```bash
   git -C <base-checkout> merge --ff-only <branch>
   ```

- Never skip hooks.
- No fast-forward possible → stop. Never create a merge commit.

**A fast-forward refuses** (either one above). Try it first; handle the base checkout only when git
refuses.

- **Local changes would be overwritten:** set the edits aside around the fast-forward.

  ```bash
  git -C <base-checkout> stash push -u -m "wrap-up <branch> <timestamp>"
  git -C <base-checkout> stash list --format='%gd %H %gs'   # note the SHA of that entry
  # fast-forward
  git -C <base-checkout> stash apply <sha>
  git -C <base-checkout> stash list --format='%gd %H %gs'   # again: the index may have moved
  git -C <base-checkout> stash drop <%gd of the line with that SHA>
  ```

  A conflict on apply → stop and hand it to the user. Report those edits as still uncommitted.

- **An untracked file would be overwritten** (often a copy from above): move it aside, fast-forward,
  then diff it with the now tracked file. Keep the copy only if it differs, and report it as an
  uncommitted edit.

## Step 8: Push and watch Actions

In Close only mode, push the current branch from this checkout (`git push`), not `<base-checkout>`.

Only when the user asked ("push and monitor actions", "push to staging", the argument `deploy`) or
said yes in Step 3.

```bash
git -C <base-checkout> push origin <base>
gh run list --commit "$(git -C <base-checkout> rev-parse HEAD)" --json databaseId,workflowName,status,conclusion
gh run watch <run-id> --exit-status
```

- Watch every run the push started, the deploy included, in the background. Runs can take a few
  seconds to show up. Still `[]` after about 30 s → no workflow ran on this push; say so.
- A run fails → read `gh run view <run-id> --log-failed`, report it and stop. Fix only after the
  user agrees.
- How a push reaches staging is project-specific. Follow the project's `CLAUDE.md`; ask when it is
  unclear.

## Step 9: Issue and PR

Only what Step 3 approved.

Every text starts with the attribution line from the user's GitHub rule. Pass it with `--body-file`
or a quoted heredoc so line breaks survive.

- **Issue comment:** what landed (base, short SHA, pushed or local only) and what is left.
- **New issue** in `FixMyBerlin/private-issues`: the problem, what landed, what is left.
- **PR:** only once the base is pushed. Comment that it landed by rebase onto `<base>` at `<sha>`,
  then close it. Base not pushed → leave the PR open and say so.

  ```bash
  gh pr comment <n> --body-file <file>
  gh pr close <n>
  ```

- **Remote branch:** delete it with `git push origin --delete <branch>` only when Step 3 said so and
  the base is pushed.

## Step 10: Runtime, branch, folders

**Runtime.** Stop and remove the dev server and Docker stack this worktree started, before the
branch and worktree go. Follow `references/runtime-cleanup.md`.

**Branch** _(land)_. Delete it only when Step 11 will archive; otherwise the worktree keeps its branch.

- The worktree has the branch checked out, so detach first.
- The rebased branch no longer matches its upstream, and `git branch -d` checks against the
  upstream. So drop the upstream once the base contains the branch.

```bash
git -C <base-checkout> merge-base --is-ancestor <branch> <base>   # must succeed
git switch --detach
git branch --unset-upstream <branch>                              # only if it has one
git -C <base-checkout> branch -d <branch>
git branch --list <branch>                                        # must print nothing
```

**Worktree** _(land)_. Archiving the session in Step 11 removes it. Never `git worktree remove` the folder
this session runs in. Without the desktop app, tell the user to run
`git -C <base-checkout> worktree remove <worktree-path>`, or `git worktree prune` once the folder is
gone.

**When the worktree stays** _(land)_ (PR kept, landing stopped, user keeps it): delete its rebuildable
folders.

- Not while you wait for an answer. Never in the primary checkout.
- Skip it when a dev process runs in the worktree, or its Docker stack is up:

  ```bash
  lsof -a -d cwd -c node -c bun -c cargo -c python | grep -F <worktree-path>
  ```

```bash
git -C <worktree-path> ls-files -oi --exclude-standard --directory \
  | grep -E '(^|/)(node_modules|target|\.venv|\.next)/$'
```

Skip a `target` without a sibling `Cargo.toml` and a `.venv` without a sibling lockfile. Delete the
rest with `rm -rf "<worktree-path>/<folder>"`.

**Local leftovers** (both modes). Clean up what this session or an earlier one left in this repo.
Decide yourself; the user does not track these. Ask only about unique work.

```bash
git worktree list
git branch --format='%(refname:short) %(upstream:short)'
```

- **Backup and scratch branches** this session created (`backup/*`, temporary branches): delete
  when `git cherry -v <base> <branch>` shows no `+` line, or the user confirmed the rewrite they
  guarded. Pushed backups stay unless the user asked.
- **Other worktrees of this repo** (not this session's own): remove with `git worktree remove
<path>` and delete their branch when all hold:
  - no live session runs in them (`list_sessions` with `include_archived: true`: archived, or no
    session for that path),
  - the tree is clean (`git -C <path> status --porcelain` prints nothing),
  - `git cherry -v <base> <branch-or-HEAD>` shows no `+` line, or each `+` commit is already on the
    base in other form (compare the diff).
- **Unique work found** (a `+` commit, uncommitted files): small and clearly still right → adopt it
  on the base as its own commit and name it in the summary; otherwise keep the worktree and ask in
  the summary.

## Step 11: Summary, then archive

Summary, terse, facts adapted:

```markdown
**Landed** `<branch>` on `<base>` (`<repo>`): N commits, `<base>` now at `<short-sha>`
(pushed / M ahead of `origin/<base>`). Actions: … (or: not pushed)

**Review:** … (level, findings fixed / left, or why skipped)
**Docs / issue / PR:** … (or: nothing to do)
**Cleanup:** branch deleted, Docker stack `<stack-id>` removed / kept because …, files copied …,
leftover worktrees and branches removed / kept because …
**Skipped:** … (one line each)

Continue in `<base-checkout>` on `<base>`.
```

In Close only mode the first line reads: **Closed** `<branch>` in `<checkout>`: N new commits,
pushed / M unpushed. Drop the "Continue in" line.

Then archive with `archive_session` (`session_id: "self"`, reason "wrap-up: `<branch>` landed on
`<base>`", or "wrap-up: session closed" in Close only mode). Archive only when both hold:

- every step passed or was skipped for a reason, and
- the user typed `/wrap-up`, asked to archive, or said yes in Step 3.

Anything stopped or open → do not archive; say what is left.

## Safety

- No force push, no hard reset without a yes. `git branch -D` only for leftovers that pass the
  check under Local leftovers, otherwise with a yes.
- No `git stash drop` or `git stash clear` of a stash this close did not create, without a yes.
- Never rewrite pushed history while tidying commits.
- Docker: only resources of this worktree's stack; never prune globally.

## Related

skill `catch-up` (bring an old session up to date) | skill `clean-commits` | skill `decision-log` |
model policy (`~/.claude/rules/model-policy.md`, skill `model-policy-setup`) | skill
`user-changelog`

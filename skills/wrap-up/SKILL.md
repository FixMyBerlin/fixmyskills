---
name: wrap-up
description: >-
  Wrap up a worktree session: settle the chat, clean commits, review, docs, issue, land on develop
  or main, clean up, archive. Use for "wrap up", "close worktree", "bring das auf develop",
  "land/merge on develop" or "räum den worktree auf".
user-invocable: true
argument-hint: '[develop|main] [deploy] [review focus]'
---

# Wrap up

Finish a Claude Code desktop session that works in a linked worktree: settle the chat, clean the
commits, review what is not reviewed yet, check docs and issues, land the branch on the base
branch, clean up, and archive the session. Run it from the worktree you want to close.

Each step decides whether it applies. Skip what does not, and name skipped steps in the summary in
a few words.

This skill lands by rebase and fast-forward from the worktree. Work that should land through a
pull request follows a different workflow and does not use it.

Use `git -C <path>` instead of `cd` between worktrees. No push unless the user asked for it. Stop
on any stop condition and say why.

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

In parallel:

```bash
git rev-parse --show-toplevel --git-dir --git-common-dir
git branch --show-current
git status -sb
git worktree list
git stash list
```

- **Linked worktree:** `--git-dir` differs from `--git-common-dir`. Equal → primary checkout,
  stop.
- **Base branch:** the one the user named; else `develop` if it exists; else `main`. The base
  checkout is the path in `git worktree list` with that branch; none → stop.
- **Stop** on detached HEAD, when the current branch is the base, or during a rebase, merge or
  cherry-pick.
- `git rev-list --count <base>..HEAD` is zero and the tree is clean → nothing to land: still run
  Steps 2 and 3, skip Steps 4 to 9.
- Note an upstream (`git rev-parse --abbrev-ref @{upstream}`) and an open PR
  (`gh pr list --head <branch> --state open`) for Step 3.

## Step 2: Chat settled

Read back over this session. Look for questions to the user that got no answer, steps you said you
would verify and did not, follow-ups you promised, and side sessions still working
(`list_sessions` with `linked: true`). If anything is open, stop: list it and ask whether to finish
it first or close anyway.

## Step 3: Questions up front

The user should not have to come back to this session halfway through. Collect every decision the
close needs and ask them in one ask-question call (at most four questions; merge or drop the least
important). Nothing to decide → skip.

- **Pushed branch:** the branch has an upstream → landing rewrites its pushed commits. Offer "land
  anyway, delete the remote branch", "land anyway, keep it", or stop.
- **Open PR** for the branch: close it after landing with a comment that it landed by rebase, or
  leave it.
- **Issue:** look for a related issue: `Ping` lines and issue links in commits and chat, the branch
  name, `gh issue list --search "<topic>"` in this repo and in `FixMyBerlin/private-issues`. Read
  it with `gh issue view <n> --comments`. When its body or a recent comment already gives the
  current status, there is nothing to write. Otherwise offer a status comment (give its gist) or
  none. No issue → offer to create one in `FixMyBerlin/private-issues`, or none.
- **Push and watch:** only when the user has not said yet and the repo has workflows that run on a
  push to the base (`.github/workflows`).
- **Stashes** of this branch: stashes are repo-wide, so attribute each via `WIP on <branch>:` and
  `git stash show --stat`. Offer commit the contents, drop, or keep and stop the close.
- **Leftovers whose fate is unclear:** untracked files (see Step 7), a Docker volume that may hold
  unique data (see `references/runtime-cleanup.md`).
- **Archive:** when the user did not type `/wrap-up` and did not ask to archive, ask whether
  to archive the session at the end.

Never write to GitHub without a yes from this step or from the user's request.

## Step 4: Commits

Run skill `clean-commits`: it commits a dirty tree and tidies unpushed commits (groups, fixups,
messages). On a branch with an upstream, use `@{upstream}` as the autosquash base so pushed commits
stay as they are. Then go on; the review in Step 5 replaces a stop for reading the commits.

## Step 5: Review

Find in this chat the last review (a `/code-review` run or a review subagent) and what it covered.
Review only what came after it, or `<base>..HEAD` when there was none. Step 4 may have squashed
reviewed commits: match them by content (`git range-diff`), not by SHA.

Skip when nothing new came in or the change is trivial (copy, a config line, docs only), and say
so. The user may also say whether to review and what to focus on.

Reviewer model and effort follow the "Code review" section of the model policy
(`~/.claude/rules/model-policy.md`). Use `/code-review high` for algorithms, data processing,
geometry, auth or migrations, and pass the user's focus in words. Fix confirmed findings, fold the
fixes into their commits with `clean-commits`, and name what you left unfixed.

## Step 6: Docs

Check `<base>..HEAD` against the repo's docs:

- A decision this session weighed between options (algorithm, threshold, data source, design) →
  record it with skill `decision-log` when the project's `CLAUDE.md` opts in, else where the
  project keeps decisions.
- A hand-kept `CHANGELOG` → add the entry. Generated changelogs (skill `user-changelog`) stay.
- README and docs that describe the changed behaviour → still true? They state the current
  decision and its reason, not its history.

Commit doc changes with `clean-commits`.

## Step 7: Land on the base branch

**Untracked files** (`git status --porcelain -u`, plus `--ignored`): copy what is worth keeping
(plan or note `.md` files the user still wants) into the base checkout at the same path. Plans
under `~/.claude/plans/` need no copy. Never copy env files, secrets, worktree-only stack config,
`node_modules`, builds or caches.

**Rebase onto the local base, then fast-forward the base in its own worktree:**

```bash
git rebase <base>
git -C <base-checkout> merge --ff-only <branch>
```

- When Step 8 will push, take the remote in first: `git fetch origin <base>` and
  `git -C <base-checkout> merge --ff-only origin/<base>`, then rebase.
- Resolve conflicts; never skip hooks. No fast-forward possible → stop, no merge commit.
- Base checkout has uncommitted edits → set them aside around the fast-forward:
  `git -C <base-checkout> stash push -u -m "wrap-up <branch> <timestamp>"`, note its SHA
  from `git stash list --format='%H %gs'`, `stash apply <sha>` after, then drop the entry you find
  again by its message. A conflict on apply → stop and hand it to the user. Report those edits as
  still uncommitted.
- A fast-forward that refuses because an untracked file would be overwritten → move the copy aside
  and re-land it after.

## Step 8: Push and watch Actions

Only when the user asked ("push and monitor actions", "push to staging") or said yes in Step 3.

```bash
git -C <base-checkout> push origin <base>
gh run list --branch <base> --limit 5
gh run watch <run-id> --exit-status
```

Watch every run the push started, the deploy included, in the background. A failure → read
`gh run view <run-id> --log-failed`, report it and stop; fix only after the user agrees. How a
push reaches staging is project-specific: follow its `CLAUDE.md`, ask when unclear.

## Step 9: Issue and PR

Only what Step 3 approved. Every text starts with the attribution line of the user's GitHub rule;
pass it with `--body-file` or a quoted heredoc so line breaks survive.

- **Issue comment:** what landed (base, short SHA, pushed or local only) and what is left.
- **New issue** in `FixMyBerlin/private-issues`: the problem, what landed, what is left.
- **PR:** close it with `gh pr close <n> --comment` saying it landed by rebase onto `<base>` at
  `<sha>`, only once the base is pushed. Base not pushed → leave the PR open and say so.
- **Remote branch:** delete it (`git push origin --delete <branch>`) only when Step 3 said so.

## Step 10: Runtime, branch, folders

**Runtime:** stop and remove the dev server and Docker stack this worktree started, before the
branch and worktree go: see `references/runtime-cleanup.md`.

**Branch**, only when Step 11 will archive (otherwise the worktree keeps its branch). A worktree
cannot delete the branch it has checked out, so detach first. A rebased branch no longer matches
its upstream, so drop the upstream once the base contains it:

```bash
git -C <base-checkout> merge-base --is-ancestor <branch> <base>   # must succeed
git switch --detach
git branch --unset-upstream <branch>   # only if it has one
git -C <base-checkout> branch -d <branch>
```

`-D` only when the user allows deleting an unmerged branch. Confirm with `git branch` that it is
gone.

**Worktree:** archiving the session in Step 11 removes it; do not `git worktree remove` the folder
this session runs in. Without the desktop app, tell the user to run
`git -C <base-checkout> worktree remove <worktree-path>` (or `git worktree prune` once the folder
is gone).

**When the worktree stays** (PR kept, landing stopped, user keeps it): delete its rebuildable
folders, but not while you wait for an answer and never in the primary checkout. Skip it if
`lsof -d cwd | grep -F <worktree-path>` lists a process or its Docker stack is up.

```bash
git -C <worktree-path> ls-files -oi --exclude-standard --directory | grep -E '(^|/)(node_modules|target|\.venv|\.next)/$'
```

Skip a `target` without a sibling `Cargo.toml` and a `.venv` without a lockfile. Delete the rest
with `rm -rf "<worktree-path>/<folder>"`.

## Step 11: Summary, then archive

Summary, terse, facts adapted:

```markdown
**Landed** `<branch>` on `<base>` (`<repo>`): N commits, `<base>` now at `<short-sha>`
(pushed / M ahead of `origin/<base>`). Actions: … (or: not pushed)

**Review:** … (level, findings fixed / left, or why skipped)
**Docs / issue / PR:** … (or: nothing to do)
**Cleanup:** branch deleted, Docker stack `<stack-id>` removed / kept because …, files copied …
**Skipped:** … (one line each)

Continue in `<base-checkout>` on `<base>`.
```

Then archive with `archive_session` (`session_id: "self"`, reason "wrap-up: `<branch>`
landed on `<base>`"), only when every step passed or was skipped for a reason, and the user typed
`/wrap-up`, asked to archive, or said yes in Step 3. Anything stopped or open → do not
archive; say what is left.

## Safety

- No push, no force push, no hard reset, no deleting remote branches unless asked.
- No GitHub comment, issue or PR change without a yes.
- No `git stash drop` or `clear` of a stash this close did not create, without a yes.
- Never rewrite pushed history while tidying commits.
- Docker: only resources named after this worktree's stack; never prune globally.

## Related

skill `catch-up` (bring an old session up to date) | skill `clean-commits` | skill `decision-log` | model policy (`~/.claude/rules/model-policy.md`,
skill `model-policy-setup`) | skill `user-changelog`

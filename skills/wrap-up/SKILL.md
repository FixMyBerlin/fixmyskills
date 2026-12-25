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
  rebase and fast-forward on the base branch, then removes this session's branch and worktree.
- **Close only:** the session works in the primary checkout, or on the base branch itself. Nothing
  is landed; the skill settles, commits, reviews, documents, optionally pushes, cleans up and
  archives. Steps marked _(land)_ are skipped.

Work that should land through a pull request does not use this skill.

Rules for every step:

- Each step decides whether it applies. Skip what does not, and name each skipped step in the
  summary in a few words.
- Use `git -C <path>` instead of `cd` between worktrees.
- No push unless the user asked for it.
- A request for only a part ("land this", "bring it on develop") never drops Steps 1 to 5. Only their
  own rules skip them.
- On a stop condition, stop and say why.

## Checklist

```
- [ ] Step 1: Context
- [ ] Step 2: Chat settled
- [ ] Step 3: Questions up front
- [ ] Step 4: Commits (skill clean-commits)
- [ ] Step 5: Review
- [ ] Step 6: Docs
- [ ] Step 7: Land on the base branch (land); untracked files
- [ ] Step 8: Push and watch Actions (only on request)
- [ ] Step 9: Issue and PR (only what Step 3 approved)
- [ ] Step 10: Runtime, branch, folders, local leftovers
- [ ] Step 11: Summary, then archive
```

## Step 1: Context

Run in parallel:

```bash
git rev-parse --path-format=absolute --show-toplevel --git-dir --git-common-dir
git branch --show-current
git status
git worktree list --porcelain
git branch --format='%(refname:short) %(worktreepath)'
git stash list
```

- **Base branch:** the one the user named; else `develop` when this succeeds; else `main`.

  ```bash
  git show-ref --verify -q refs/heads/develop
  ```

- **Stop** on detached HEAD, or when the first lines of `git status` say a rebase, merge or
  cherry-pick is in progress.
- **Mode:**
  - **Land:** a linked worktree (`--git-dir` differs from `--git-common-dir`) on a branch other
    than the base. The base checkout is the path in `git worktree list` that has the base checked
    out; none → stop.
  - **Close only:** the primary checkout (`--git-dir` equals `--git-common-dir`), or the current
    branch is the base. On a feature branch in the primary checkout, do not land; name the branch
    in the summary and say landing needs a worktree session or the user's own merge.
- **`<range>`:** the commits this session owns. Steps 4, 5 and 6 work on it.
  - Land: `<base>..HEAD`, plus this session's commits (from the chat) that are already on the base
    but not pushed (`origin/<base>..<base>`; no `origin/<base>` → none are pushed).
  - Close only: the commits this session made (from the chat), never older than `@{upstream}`.
    No upstream → `<base>..HEAD`; on the base itself, all commits this session made.
- **Nothing to do in git:** the tree is clean and `<range>` is empty. Still run Steps 2 and 3, then
  skip Steps 4 to 9.
- For Step 3 _(land)_, note whether the branch is pushed (`git ls-remote --heads origin <branch>`
  prints a line) and an open PR (`gh pr list --head <branch> --state open`). Skip both lookups on
  the base branch.
- **Local leftovers:** the porcelain list shows the other worktrees; branches with an empty path
  are checked out nowhere. Test them for unique work now (Step 10, Local leftovers), so that work
  can be adopted before Step 5 and gets reviewed and pushed with the rest.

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
the stash, keep the volume, do not rewrite commits on the base, do not archive. Name each in the
summary. Nothing to decide → skip this step.

- **Pushed branch** _(land)_: landing rewrites its pushed commits. Offer: "land anyway, delete the
  remote branch", "land anyway, keep it", or stop. Deleting the remote branch while the PR stays
  open makes GitHub close the PR. Delete it only once the base is pushed; else keep it and report.
- **Open PR** _(land)_: offer to close it after landing with a comment that it landed by rebase, or
  to leave it.
- **Other sessions' commits on top:** check the commits of `<range>` that are already on the base
  against `clean-commits` now. Ask only when some need tidying and other sessions' commits lie on top
  of them. Offer: rewrite, or leave them. Name the branches that must rebase after a rewrite
  (`git branch --contains <oldest commit to rewrite>`).
- **Issue:** look for a related issue:
  - `Ping` lines and issue links in commits and chat, and the branch name;
  - `gh issue list --search "<topic>"` in this repo and in `FixMyBerlin/private-issues`.

  Read a found issue with `gh issue view <n> --comments`. Its body or a recent comment already gives
  the current status → nothing to write. Otherwise offer a status comment (give its gist) or none.
  No issue → offer to create one in `FixMyBerlin/private-issues`, or none.

- **Push and watch:** ask only when the user has not said yet and `.github/workflows` has workflows
  that run on a push of the branch.
- **Stashes of this branch:** stashes are repo-wide. Attribute each by its `WIP on <branch>:` or
  `On <branch>:` prefix and `git stash show --stat`. Offer: commit the contents, drop, or keep
  (stashes survive the worktree removal; name it in the summary).
- **Leftovers whose fate is unclear:** untracked files when Step 7 applies (not in the primary
  checkout), and a Docker volume that may hold unique data (see `references/runtime-cleanup.md`,
  steps 1 to 3).
- **Archive:** the user did not type `/wrap-up` and did not ask to archive → ask whether to archive
  the session at the end.

Never write to GitHub without a yes from this step or from the user's request.

## Step 4: Commits

Run skill `clean-commits`. It commits a dirty tree and tidies the commits in `<range>` (groups,
fixups, messages). Commits outside `<range>` keep their content and message.

On a pushed branch, use `origin/<branch>` as the autosquash base, so pushed commits stay as they
are.

**Commits already on the base.** With other sessions' commits on top, rewrite only after a yes in
Step 3; without it, a later fix becomes a new commit. To rewrite:

1. Keep the old state as a `backup/` branch and name it in the summary.
2. Rebuild the history in a temporary worktree. The final tree may differ only by fixes you folded in.
3. In the base checkout run `git reset --keep <new-tip>`. The base moved since 1 → rebuild on its new
   tip.
4. _(land)_ Move this session's branch over: `git rebase --onto <base> <backup-branch>`.

Then go on. Do not stop for the user to read the commits; Step 5 reviews them.

## Step 5: Review

Find the last review in this chat (a `/code-review` run or a review subagent) and what it covered.
Review only what came after it. No earlier review → review `<range>`.

Step 4 may have squashed reviewed commits. Match them by content with `git range-diff`, not by SHA.

Skip when nothing new came in or the change is trivial (copy, a config line, docs only), and say so.
The user may also say whether to review and what to focus on.

- Pick reviewer model and effort from the "Code review" section of
  `~/.claude/rules/model-policy.md`.
- Default: `/code-review medium`. `high` for algorithms, data processing, geometry, auth or
  migrations.
- Pass the user's focus in words.
- Fix confirmed findings. Fold the fixes into their commits with `clean-commits`.
- Name the findings you left unfixed.

## Step 6: Docs

Check `<range>` against the repo's docs:

- **Decision** this session weighed between options (algorithm, threshold, data source, design):
  record it with skill `decision-log` when the project's `CLAUDE.md` names that skill. Otherwise
  record it where the project keeps decisions.
- **Hand-kept `CHANGELOG`:** add the entry. Leave generated changelogs (skill `user-changelog`) as
  they are.
- **README and docs** that describe the changed behaviour: check they are still true. They state the
  current decision and its reason, not its history.

Fold doc changes into the commits they belong to with `clean-commits`.

## Step 7: Land on the base branch _(land)_

**Untracked files.** Do this part in Close only mode too, but only in a linked worktree on the base:
archiving removes that worktree with its ignored files. Skip it in the primary checkout.

List them with `git status --porcelain --ignored`. It collapses directories; look into those that
may hold notes or plans (`ls <dir>`).

- Copy what is worth keeping (plan or note `.md` files the user still wants) into the base checkout
  at the same path. In Close only mode copy into the primary checkout.
- Plans under `~/.claude/plans/` need no copy.
- Never copy env files, secrets, worktree-only stack config, `node_modules`, builds or caches.

**Land in this order** _(land)_:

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

Only when the user asked ("push and monitor actions", "push to staging", the argument `deploy`) or
said yes in Step 3.

**Land:** push the base from its checkout.

```bash
git -C <base-checkout> push origin <base>
gh run list --commit "$(git -C <base-checkout> rev-parse HEAD)" \
  --json databaseId,workflowName,status,conclusion
gh run watch <run-id> --exit-status
```

**Close only:** push the current branch from this checkout, then watch its runs the same way.

```bash
git push
gh run list --commit "$(git rev-parse HEAD)" \
  --json databaseId,workflowName,status,conclusion
```

No upstream, or the push is rejected (remote ahead) → stop and report; no force.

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

- **Issue comment:**
  - Land: what landed (base, short SHA, pushed or local only) and what is left.
  - Close only: what was committed (branch, short SHA, pushed or local) and what is left.
- **New issue** in `FixMyBerlin/private-issues`: the problem, what landed or was committed, what is
  left.
- **PR** _(land)_: only once the base is pushed. Comment that it landed by rebase onto `<base>` at
  `<sha>`, then close it. Base not pushed → leave the PR open and say so.

  ```bash
  gh pr comment <n> --body-file <file>
  gh pr close <n>
  ```

- **Remote branch** _(land)_: delete it with `git push origin --delete <branch>` only when Step 3
  said so and the base is pushed.

## Step 10: Runtime, branch, folders, local leftovers

**Runtime.** Stop and remove the dev server and Docker stack this session started, before the
branch and worktree go. Follow `references/runtime-cleanup.md`. In Close only mode in the primary
checkout, stop only the dev server and containers this session started; leave the project's
everyday stack.

**Branch** _(land)_. Delete it only when Step 11 will archive; otherwise the worktree keeps its
branch.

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

**Worktree** _(land, and Close only in a linked worktree)_. Archiving the session in Step 11
removes it. Never `git worktree remove` the folder this session runs in. Without the desktop app,
tell the user to run `git -C <base-checkout> worktree remove <worktree-path>`, or
`git worktree prune` once the folder is gone.

**When the worktree stays** _(land)_ (PR kept, landing stopped, user keeps it): delete its
rebuildable folders.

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
Decide yourself; the user does not track these. Name unique work in the summary.

Never touch:

- the primary checkout, the base checkout, or this session's own checkout,
- a worktree on `main` or `develop`,
- the branches `main` and `develop`.

**Test for unique work.** Run it on the leftover's own commit, never on this session's `HEAD`:
`<ref>` is the branch name, or for a detached worktree the SHA after `HEAD` in
`git worktree list --porcelain`.

```bash
[ "$(git merge-tree --write-tree <base> <ref>)" = "$(git rev-parse '<base>^{tree}')" ]
```

- Succeeds → nothing unique. Landed by rebase or squash, or already contained.
- Fails, by a difference or a conflict → unique work. Keep it.

**Other worktrees.** Remove one only when all hold:

1. **Session:** call `list_sessions` with `include_archived: true` and `limit: 200`. Match the
   worktree path against the `cwd` of each row.
   - Its session is archived → go on.
   - No session found → go on only when the path is under `.claude/worktrees/` and no process has
     its cwd there (the `lsof` line above).
   - A session that is not archived, even an idle one → keep the worktree, and name it in the
     summary with a link to the session.
2. **Commits:** the test above passes.
3. **Files:** `git -C <path> status --porcelain --ignored`. Rebuildable folders (`node_modules`,
   `target`, `.venv`, `.next`, `dist`, caches) and env files are fine. Look into everything else;
   notes, plans, results or local data → keep the worktree and name it.
4. **Runtime:** run `references/runtime-cleanup.md` with `<path>`. A possibly unique Docker volume
   → keep the worktree and name the volume.

Then remove it and its branch (see Delete below):

```bash
git worktree remove <path>
```

- Never `git worktree remove --force`. A refusal or a lock → keep it and name it.
- Stashes are repo-wide and survive.

**Other local branches** (checked out nowhere, other than `main` and `develop`: `backup/*`,
`claude/*`, scratch): delete one when the test passes; otherwise keep and name it. Pushed backups
and the backup from Step 4 stay unless the user asked.

**Delete.** Use `-D`: a branch landed by rebase or squash fails `-d`. Put `<branch>` and its short
SHA in the summary; that is the only way back (`git branch <branch> <sha>`). Also run
`git worktree prune` for entries marked `prunable`.

```bash
git branch -D <branch>
```

**Adopt unique work** only when all hold, and do it in Step 1 so Steps 4 to 6 cover it:

- it is committed work: at most one or two commits,
- they cherry-pick cleanly onto this session's `HEAD` (in Land mode it lands with the branch),
- the project's checks stay green.

Never adopt uncommitted files of another session. Name adopted commits in the summary. Removal
stays here: the test passes once the adopted commits are on the base.

Kept leftovers do not block archiving; name each with its reason.

## Step 11: Summary, then archive

Summary, terse, facts adapted:

```markdown
**Landed** `<branch>` on `<base>` (`<repo>`): N commits, `<base>` now at `<short-sha>`
(pushed / M ahead of `origin/<base>`). Actions: … (or: not pushed)

**Review:** … (level, findings fixed / left, or why skipped)
**Docs / issue / PR:** … (or: nothing to do)
**Cleanup:** branch deleted, Docker stack `<stack-id>` removed / kept because …, files copied …
**Leftovers:** removed worktrees and deleted branches (`<branch>` at `<short-sha>`), adopted
commits, kept ones with the reason (session link, unique work, volume)
**Skipped:** … (one line each)

Continue in `<base-checkout>` on `<base>`.
```

In Close only mode the first line reads: **Closed** `<branch>` in `<checkout>`: N new commits,
pushed / M unpushed. Drop the "Continue in" line.

Then archive with `archive_session` (`session_id: "self"`, reason "wrap-up: `<branch>` landed on
`<base>`", or "wrap-up: session closed" in Close only mode). Archive only when both hold:

- every step passed or was skipped for a reason, and
- the user typed `/wrap-up`, asked to archive, or said yes in Step 3.

Anything stopped or open → do not archive; say what is left. Kept leftovers are not open.

## Safety

- No force push, no hard reset without a yes. `git branch -D` only for branches that pass the test
  under Local leftovers, otherwise with a yes. Never `git worktree remove --force`.
- No `git stash drop` or `git stash clear` of a stash this close did not create, without a yes.
- Never rewrite pushed history while tidying commits.
- Docker: only resources of the stack being cleaned up, and those labelled with this session's id;
  never prune globally.

## Related

skill `catch-up` (bring an old session up to date) | skill `clean-commits` | skill `decision-log` |
model policy (`~/.claude/rules/model-policy.md`, skill `model-policy-setup`) | skill
`user-changelog`

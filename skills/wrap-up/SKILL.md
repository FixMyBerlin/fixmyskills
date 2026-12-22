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

Close a Claude Code desktop session that works in a linked worktree. Run it from that worktree.

The skill lands by rebase and fast-forward from the worktree. Work that should land through a pull
request does not use this skill.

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
git status -sb
git worktree list
git stash list
```

- **Linked worktree:** `--git-dir` differs from `--git-common-dir`. Equal → primary checkout: stop.
- **Base branch:** the one the user named; else `develop` if it exists; else `main`.
- **Base checkout:** the path in `git worktree list` that has the base checked out. None → stop.
- **Stop** on detached HEAD, when the current branch is the base, or during a rebase, merge or
  cherry-pick.
- **Nothing to land:** `git rev-list --count <base>..HEAD` is zero and the tree is clean. Still run
  Steps 2 and 3, then skip Steps 4 to 9.
- For Step 3, note the upstream (`git rev-parse --abbrev-ref @{upstream}`) and an open PR
  (`gh pr list --head <branch> --state open`).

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
important. Nothing to decide → skip this step.

- **Pushed branch:** the branch has an upstream, so landing rewrites its pushed commits. Offer:
  "land anyway, delete the remote branch", "land anyway, keep it", or stop.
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
  `On <branch>:` prefix and `git stash show --stat`. Offer: commit the contents, drop, or keep and
  stop the close.
- **Leftovers whose fate is unclear:** untracked files (see Step 7), and a Docker volume that may
  hold unique data (see `references/runtime-cleanup.md`, steps 1 to 3).
- **Archive:** the user did not type `/wrap-up` and did not ask to archive → ask whether to archive
  the session at the end.

Never write to GitHub without a yes from this step or from the user's request.

## Step 4: Commits

Run skill `clean-commits`. It commits a dirty tree and tidies unpushed commits (groups, fixups,
messages).

On a branch with an upstream, use `@{upstream}` as the autosquash base, so pushed commits stay as
they are.

Then go on. Do not stop for the user to read the commits; Step 5 reviews them.

## Step 5: Review

Find the last review in this chat (a `/code-review` run or a review subagent) and what it covered.
Review only what came after it. No earlier review → review `<base>..HEAD`.

Step 4 may have squashed reviewed commits. Match them by content with `git range-diff`, not by SHA.

Skip when nothing new came in or the change is trivial (copy, a config line, docs only), and say so.
The user may also say whether to review and what to focus on.

- Pick reviewer model and effort from the "Code review" section of `~/.claude/rules/model-policy.md`.
- Use `/code-review high` for algorithms, data processing, geometry, auth or migrations.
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

## Step 7: Land on the base branch

**Untracked files.** List them with `git status --porcelain --untracked-files=all --ignored`.

- Copy what is worth keeping (plan or note `.md` files the user still wants) into the base checkout
  at the same path.
- Plans under `~/.claude/plans/` need no copy.
- Never copy env files, secrets, worktree-only stack config, `node_modules`, builds or caches.

**Rebase onto the local base, then fast-forward the base in its own checkout:**

```bash
git rebase <base>
git -C <base-checkout> merge --ff-only <branch>
```

- **Step 8 will push:** bring in the remote first, then rebase:

  ```bash
  git fetch origin <base>
  git -C <base-checkout> merge --ff-only origin/<base>
  ```

- Resolve conflicts. Never skip hooks.
- No fast-forward possible → stop. Never create a merge commit.
- **Base checkout has uncommitted edits:** set them aside around the fast-forward.

  ```bash
  git -C <base-checkout> stash push -u -m "wrap-up <branch> <timestamp>"
  git -C <base-checkout> stash list --format='%H %gs'   # note the SHA of that entry
  # fast-forward
  git -C <base-checkout> stash apply <sha>
  git -C <base-checkout> stash drop stash@{<n>}         # the entry with that message
  ```

  A conflict on apply → stop and hand it to the user. Report those edits as still uncommitted.

- **Fast-forward refuses because an untracked file would be overwritten** (often a copy from above):
  move that file aside, fast-forward, then put the copy back.

## Step 8: Push and watch Actions

Only when the user asked ("push and monitor actions", "push to staging") or said yes in Step 3.

```bash
git -C <base-checkout> push origin <base>
gh run list --commit <sha> --json databaseId,workflowName,status
gh run watch <run-id> --exit-status
```

- Watch every run the push started, the deploy included, in the background. Runs can take a few
  seconds to show up.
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
- **PR:** only once the base is pushed, close it with `gh pr close <n> --comment "…"`: it landed by
  rebase onto `<base>` at `<sha>`. Base not pushed → leave the PR open and say so.
- **Remote branch:** delete it with `git push origin --delete <branch>` only when Step 3 said so.

## Step 10: Runtime, branch, folders

**Runtime.** Stop and remove the dev server and Docker stack this worktree started, before the
branch and worktree go. Follow `references/runtime-cleanup.md`.

**Branch.** Delete it only when Step 11 will archive; otherwise the worktree keeps its branch.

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

Use `-D` only when the user allows deleting an unmerged branch.

**Worktree.** Archiving the session in Step 11 removes it. Never `git worktree remove` the folder
this session runs in. Without the desktop app, tell the user to run
`git -C <base-checkout> worktree remove <worktree-path>`, or `git worktree prune` once the folder is
gone.

**When the worktree stays** (PR kept, landing stopped, user keeps it): delete its rebuildable
folders.

- Not while you wait for an answer. Never in the primary checkout.
- Skip it when `lsof -d cwd | grep -F <worktree-path>` lists a process, or its Docker stack is up.

```bash
git -C <worktree-path> ls-files -oi --exclude-standard --directory \
  | grep -E '(^|/)(node_modules|target|\.venv|\.next)/$'
```

Skip a `target` without a sibling `Cargo.toml` and a `.venv` without a sibling lockfile. Delete the
rest with `rm -rf "<worktree-path>/<folder>"`.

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

Then archive with `archive_session` (`session_id: "self"`, reason "wrap-up: `<branch>` landed on
`<base>`"). Archive only when both hold:

- every step passed or was skipped for a reason, and
- the user typed `/wrap-up`, asked to archive, or said yes in Step 3.

Anything stopped or open → do not archive; say what is left.

## Safety

- No push, no force push, no hard reset, no deleting remote branches unless asked.
- No GitHub comment, issue or PR change without a yes.
- No `git stash drop` or `git stash clear` of a stash this close did not create, without a yes.
- Never rewrite pushed history while tidying commits.
- Docker: only resources of this worktree's stack; never prune globally.

## Related

skill `catch-up` (bring an old session up to date) | skill `clean-commits` | skill `decision-log` |
model policy (`~/.claude/rules/model-policy.md`, skill `model-policy-setup`) | skill
`user-changelog`

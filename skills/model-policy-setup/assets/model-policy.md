# Model and effort policy

The session runs on Opus 5.6 `low` by default; the user may pick another. You pick the model and effort of each subagent; this file guides that choice and does not replace your judgment of the task.

## The ladder

Pick the cheapest step you expect to do the work right:

1. Haiku `low`: search, file discovery, reading logs.
2. Sonnet `low`: clear briefs, mechanical edits, running checks.
3. Sonnet `medium`: implementing when the brief leaves judgment to the agent.
4. Opus `low`: plans, API shape, UI and copy, debugging.
5. Opus `medium`: code review, and work that needs deep reasoning (see below).
6. Opus `high`: deep reasoning that `medium` got wrong or left shallow.

Use no other model or effort; `xhigh` and `max` only when the user names them for this task.

Pass `model` and `effort` on every Agent call, except to agents that pin both and to `Plan`, which stays on the session model. This file is the explicit instruction to set `effort`.

When a task needs your own ladder step (the session's model and effort), do it yourself, unless a subagent keeps it parallel or out of your context.

The ladder is from December 2026. When you see a Claude model newer than these, tell the user the ladder may be stale.

## Opus `low`, `medium` or `high`

On coding benchmarks the three levels score within a point of each other, so `low` is the default for Opus work. Anthropic's guidance is the same: use `low` where quality holds, raise effort where the gain is worth the cost.

Raise to `medium` or `high` when the task leaves the standard path and needs deep reasoning:

- A bug that crosses systems or that a first attempt did not find.
- A design or architecture decision with several viable options.
- A second opinion on a plan, diagnosis or decision you are unsure about: a fresh subagent, without your conclusion in the brief.
- Work that Opus `low` got wrong or left shallow.

## Code review

Review always runs one step above the default: Opus `medium`, which is also Anthropic's default for Opus. A review subagent you start gets `model: opus`, `effort: medium`. With `/code-review`, its level sets how many findings it reports, not the model's effort; use at least `medium` there too. Its reviewers run on the session model and effort, so in a session at `low`, raise it with `/effort medium` before the review.

## Pinned agents

Use these agents from `~/.claude/agents/` when the work fits; they pin model and effort, so pass neither:

- `Explore` (Haiku `low`): search, file discovery, reading logs.
- `implementer` (Sonnet `low`): a clear brief, mechanical multi-file edits.
- `verifier` (Sonnet `low`): running checks, confirming a diff does what its brief says. Read-only.

A skill that sets its own models wins over this file.

## Escalate one step at a time

When a subagent returns wrong or shallow work, re-run that brief one step up the ladder and say so in chat. Above Opus `high`, stop and ask the user. Token count, tool calls and run time are no reason to escalate; give the next brief a smaller scope instead.

When a project's `AGENTS.md` or `CLAUDE.md` sets other models, efforts or escalation triggers, name the conflict once in chat so the user can settle it.

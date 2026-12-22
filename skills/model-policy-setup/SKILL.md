---
name: model-policy-setup
description: >-
  Install the FMC model and effort policy for subagents into ~/.claude. Run once per machine and
  after the policy changed.
user-invocable: true
disable-model-invocation: true
---

# Model policy setup

A skill loads only when called, so the policy cannot live in a skill. This skill copies it into the user-level Claude Code config, where it applies to every session in every project:

- `~/.claude/rules/model-policy.md`: the ladder, effort choice, code review, escalation. Loaded every session.
- `~/.claude/agents/Explore.md`: replaces the built-in `Explore`, which otherwise runs on the session model.
- `~/.claude/agents/implementer.md`, `verifier.md`: Sonnet `low` workers for edits and for read-only checks.

Install globally, then run `/model-policy-setup`:

```bash
bunx skills add FixMyBerlin/fixmyskills --skill model-policy-setup -g -a claude-code -y
```

Needs Claude Code 2.1.271 or newer. Older versions silently ignore `omitClaudeMd`, so `Explore` loads every CLAUDE.md.

## Steps

1. Run `claude --version`. If it is below 2.1.271, stop and say so.
2. Read [assets/model-policy.md](assets/model-policy.md) and every file in [assets/agents/](assets/agents/).
3. For each target file that exists and differs from its asset, show the diff and ask (AskUserQuestion): overwrite, or keep theirs. Ask on every difference, because a hand edit and an older asset version look the same.
4. Copy `assets/model-policy.md` to `~/.claude/rules/model-policy.md` and each `assets/agents/*.md` to `~/.claude/agents/`.
5. In `~/.claude/settings.json`, keep every other key and:
   - remove `env.CLAUDE_CODE_SUBAGENT_MODEL` if set, and `env` if it is then empty;
   - set `"model": "opus"`;
   - set `modelSettings["claude-opus-5-6"].effortLevel` to `"low"`. A top-level `effortLevel` in user settings is ignored for Opus 5.5 and newer.
     If `model` or that `modelSettings` entry already holds another value, show it and ask (AskUserQuestion): overwrite, or keep theirs.
6. Report what changed. Agents apply from the next delegation; the rule and the session model and effort from the next session on. An open session keeps its model and effort until changed with `/model` or `/effort`.

## Updating the ladder

Maintainers refresh the ladder in the repo, following [README.md](README.md). Then everyone re-runs `bunx skills update -g -y` and `/model-policy-setup`.

## Why each piece

- **Rule, not CLAUDE.md:** a rule file without `paths` loads at the start of every session like `CLAUDE.md`, but stays one file this skill can replace on update.
- **No `CLAUDE_CODE_SUBAGENT_MODEL`:** it would also apply to subagents that skills and workflows start without a model, such as `/code-review` reviewers. Without it, those run on the session model.
- **Explore agent:** a user-level agent with the same name replaces the built-in `Explore`, so search runs on Haiku. `Plan` stays on the session model. The built-in `Explore` starts without CLAUDE.md files, but custom agents load them all, so the replacement sets `omitClaudeMd: true`.
- **Session default:** Opus 5.6 `low` scores the same as `medium` and `high` on coding benchmarks (see [README.md](README.md)). Claude Code defaults to `medium`, so the skill sets `low`.
- **Effort:** no setting sets a default subagent effort. Agent files pin it in `effort:` frontmatter. For `general-purpose`, the rule tells the orchestrator to pass `effort` on each call.

Docs: [Subagents](https://code.claude.com/docs/en/sub-agents), [Memory and rules](https://code.claude.com/docs/en/memory), [Settings](https://code.claude.com/docs/en/settings), [Model config](https://code.claude.com/docs/en/model-config), [Effort](https://platform.claude.com/docs/en/build-with-claude/effort).

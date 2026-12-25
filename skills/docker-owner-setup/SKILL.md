---
name: docker-owner-setup
description: >-
  Install the global rule that makes every Claude Code session label the Docker containers and
  volumes it creates with its session id and purpose. Run once per machine and after the rule
  changed.
user-invocable: true
disable-model-invocation: true
---

# Docker owner setup

Parallel sessions leave containers and volumes behind, and a session that needs disk space cannot tell whose they are. A skill loads only when called, which is too late for a `docker run`. So this skill copies a short rule to `~/.claude/rules/docker-owner.md`, where every session in every project loads it.

Install globally, then run `/docker-owner-setup`:

```bash
bunx skills add FixMyBerlin/fixmyskills --skill docker-owner-setup -g -a claude-code -y
```

## Steps

1. Read [assets/docker-owner.md](assets/docker-owner.md).
2. If `~/.claude/rules/docker-owner.md` exists and differs, show the diff and ask (AskUserQuestion): overwrite, or keep theirs.
3. Copy the asset to `~/.claude/rules/docker-owner.md`.
4. Report what changed. The rule applies from the next session on; open sessions do not know it yet.

## Find the owner

Read-only. Works for labelled resources and Compose stacks:

```bash
docker ps -a --format '{{.Names}}\t{{.Label "owner.session"}}\t{{.Label "owner.purpose"}}\t{{.Label "com.docker.compose.project"}}\t{{.Label "com.docker.compose.project.working_dir"}}'
docker volume ls --format '{{.Name}}\t{{.Label "owner.session"}}\t{{.Label "owner.purpose"}}\t{{.Label "com.docker.compose.project"}}'
docker ps -a --filter volume=<volume> --format '{{.Names}}'   # containers that use a volume
```

- **`owner.session`:** look the id up with `list_sessions` (desktop app, include archived sessions).
- **Compose container:** match its `working_dir` to a session's folder; it can be a subfolder of it. Check each container, because one stack can hold containers started from different worktrees.
- **Compose volume without containers:** it has only the project name. Match that, or the prefix of the volume name, against `git worktree list` of the project.
- **No match, or the session is archived or deleted:** the owner is unknown. Ask the user; never treat it as free to delete.

## Why this way

- **Labels, not a registry file:** a registry is wrong as soon as one session forgets to update it. Labels are set once, at creation, and live and die with the resource.
- **Origin, not current owner:** Docker labels cannot change after creation. The session list shows whether that session is still active.
- **Not covered:** images, build cache, and databases inside a shared Postgres.

Docs: [Docker object labels](https://docs.docker.com/engine/manage-resources/labels/), [Memory and rules](https://code.claude.com/docs/en/memory).

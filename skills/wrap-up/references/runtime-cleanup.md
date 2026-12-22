# Worktree runtime: dev server and Docker stack

A worktree often has its own dev server and Docker Compose project; removing the folder stops
neither, so clean up before the branch and worktree go. `<worktree-path>` is this session's
worktree, or another worktree that Local leftovers in Step 10 removes.

## 1. Find what belongs to this worktree

Find the stacks started from this worktree by their compose working directory, not by a name match,
so a stack with a similar name is not hit. An env file (`.env.local`, a compose override) may name
the stack id as a hint.

```bash
docker ps -a --filter label=com.docker.compose.project.working_dir=<worktree-path> \
  --format '{{.Label "com.docker.compose.project"}}' | sort -u
```

For each stack id, list its resources by the project label:

```bash
docker ps -a --filter label=com.docker.compose.project=<stack-id> --format '{{.Names}}\t{{.Status}}'
docker volume ls --filter label=com.docker.compose.project=<stack-id> --format '{{.Name}}'
docker network ls --filter label=com.docker.compose.project=<stack-id> --format '{{.Name}}'
docker system df -v   # volume sizes, for the question in step 3
```

Also note a dev server started from this worktree: its port and which tool or terminal started it.
Nothing listed and no dev server: skip this file and say so in the summary.

## 2. Leave shared stacks alone

Never touch a stack this worktree only attached to (the develop stack, or another worktree's). In
the primary checkout, stop only what this session started; never remove the project's everyday
stack or its volumes.

## 3. Decide whether data would be lost

Do steps 1 to 3 while you collect the Step 3 questions of the skill, so the answer is there before
cleanup.

- **Reproducible volume** (seeded, or copied from another stack, nothing created in it that exists
  only there): remove it without asking.
- **Possibly unique volume** (hand-entered data, long processing or import results, diff or
  reference tables, anything the user may still want): ask in Step 3, then act.
- **Unknown origin** (you did not create the stack and cannot tell): treat it as possibly unique and
  ask.

For a leftover worktree there is nobody to ask: keep the volume and the worktree, and name them in
the summary.

When you ask, name the stack, the volume size and what would be lost. Offer: "remove", "keep the
volume, remove containers", "keep everything".

## 4. Remove

First stop the worktree's dev server, through the tool or terminal that started it.

Then remove only this stack. Never run `docker system prune` or `docker volume prune`.

```bash
docker compose -p <stack-id> down             # keeps volumes
docker compose -p <stack-id> down --volumes   # also removes its volumes
```

Run the list commands from step 1 again. Nothing with the stack id may be left, and other stacks
must still run.

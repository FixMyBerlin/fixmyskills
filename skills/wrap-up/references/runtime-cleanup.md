# Worktree runtime: dev server and Docker stack

A worktree often has its own dev server and Docker Compose project; removing the folder stops
neither, so clean up before the branch and worktree go. `<worktree-path>` is this session's
worktree, or another worktree that Local leftovers in Step 10 removes.

## 1. Find what belongs to this worktree

Find the stacks started from this worktree by their compose working directory (the worktree or a
subfolder, but not a worktree nested in the primary checkout), not by a name match, so a stack with
a similar name is not hit. An env file (`.env.local`, a compose override) may name the stack id as a
hint.

```bash
docker ps -a --format '{{.Label "com.docker.compose.project"}}\t{{.Label "com.docker.compose.project.working_dir"}}' \
  | awk -F'\t' -v p="<worktree-path>" '$2 == p || (index($2, p "/") == 1 && index($2, p "/.claude/worktrees/") != 1) {print $1}' | sort -u
```

A worktree can also start a single container inside a shared stack. So list the folders of each
stack id found. Any folder outside this worktree means the stack is shared: step 2 applies.

Compose rewrites that folder when it recreates a container, so one matching folder proves little.
The stack is also shared when its id is not unique to this worktree: a fixed `name:` in the compose
file, the primary checkout's project name, or a volume older than the worktree (`docker volume
inspect <volume> --format '{{.CreatedAt}}'`). When unsure, treat it as shared.

```bash
docker ps -a --filter label=com.docker.compose.project=<stack-id> \
  --format '{{.Names}}\t{{.Label "com.docker.compose.project.working_dir"}}'
```

For each stack id, list its resources by the project label:

```bash
docker ps -a --filter label=com.docker.compose.project=<stack-id> --format '{{.Names}}\t{{.Status}}'
docker volume ls --filter label=com.docker.compose.project=<stack-id> --format '{{.Name}}'
docker network ls --filter label=com.docker.compose.project=<stack-id> --format '{{.Name}}'
docker system df -v   # volume sizes, for the question in step 3
```

Containers and volumes created outside Compose carry the id of the session that created them (rule
from skill `docker-owner-setup`). List those of this session. For a leftover worktree, put in the id
of its session instead, only list them, and name them in the summary; no session found → skip.

```bash
id="${CLAUDE_CODE_HOST_SESSION_ID:-$CLAUDE_CODE_SESSION_ID}"   # this session only
docker ps -a --filter label=owner.session="$id" --format '{{.Names}}\t{{.Label "owner.purpose"}}'
docker volume ls --filter label=owner.session="$id" --format '{{.Name}}\t{{.Label "owner.purpose"}}'
```

Also note a dev server started from this worktree: its port and which tool or terminal started it.
Nothing listed and no dev server: skip this file and say so in the summary.

## 2. Leave shared stacks alone

Never touch a stack this worktree only attached to (the develop stack, or another worktree's), and
never run `docker compose -p <stack-id> down` on a shared stack. In the primary checkout, stop only
what this session started; never remove the project's everyday stack or its volumes.

## 3. Decide whether data would be lost

This covers volumes and labelled containers alike: a container can hold data in its own filesystem
or in an anonymous volume (`docker inspect <container> --format '{{json .Mounts}}'`).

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

Remove this session's labelled containers and volumes outside Compose by name, as step 3 allows:

```bash
docker rm -f <container>
docker volume rm <volume>
```

Run the list commands from step 1 again. Only what you decided to keep may be left, and other
stacks must still run.

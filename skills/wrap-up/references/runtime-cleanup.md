# Worktree runtime: dev server and Docker stack

A worktree often has its own dev server and its own Docker Compose project (containers, network,
database volume). Removing the folder does not stop or delete them: they keep ports and disk space
until someone cleans them up.

Do this before the branch and worktree go: the stack id usually lives in a worktree-only file
(`.env.local`, compose override) that is gone once the worktree is removed.

1. **Find what belongs to this worktree only.** Read the stack / compose project name from the
   worktree's env, then list its resources:

   ```bash
   docker ps -a --format '{{.Names}}\t{{.Status}}' | grep <stack-id>
   docker volume ls --format '{{.Name}}' | grep <stack-id>
   docker network ls --format '{{.Name}}' | grep <stack-id>
   ```

   Also note a dev server started from this worktree (its port, who started it).

2. **Never touch a stack this worktree only attached to** (the develop stack, or another
   worktree's). Shared stacks stay as they are.

3. **Decide whether anything would be lost:**

   | Volume content                                                                                                                 | Action                                           |
   | ------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------ |
   | Reproducible: seeded, or copied from another stack, nothing created in it that exists only there                               | Remove without asking                            |
   | Possibly unique: hand-entered data, long processing or import results, diff/reference tables, anything the user may still want | Ask in the up-front questions (Step 3), then act |
   | Unknown origin (you did not create the stack and cannot tell)                                                                  | Treat as possibly unique: ask                    |

   Do steps 1–3 while collecting Step 3's questions, so the answer is there before cleanup. When
   asking, name the stack, the volume size, and what would be lost; offer "remove", "keep the
   volume, remove containers", and "keep everything".

4. **Remove** (only this stack's names; no `docker system prune`, no `docker volume prune`):

   ```bash
   # stop the worktree's dev server first (the tool or terminal that started it)
   docker rm -f <stack-id>-<service>-1 …   # container names exactly as listed in 1
   docker volume rm <stack-id>_<volume> …
   docker network rm <stack-id>_default
   ```

   Verify with the three list commands from 1 that nothing with the stack id is left, and that
   other stacks are still running.

No runtime of its own (no stack id, attach-only, nothing running): skip this and say so in the
summary.

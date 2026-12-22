# Undeployed WIP (unslop-code)

Phase 4b. LLMs on a long-lived PR often add old → new compatibility and one migration per intermediate commit, although the branch never shipped. This phase asks whether the branch was deployed, then squashes or drops the old-to-new work. How to squash Prisma migrations: skill `prisma`.

## Gate: was this PR deployed?

Unless it is obvious that the branch never shipped (no production apply, no shipped URL contract, no live data on the old path), stop and propose a question before deleting or squashing:

- What we found: the new migration files on this branch and any old-format reader
- If **not** deployed: squash those files into the fewest that express the final schema; delete the old-format reader; keep only the final schema
- If **already** applied to a live DB: keep the applied migrations; only drop code dual-paths that are still unused

On “deployed” or no reply, squash no migrations and drop no persistence; list it as a follow-up.

## What to look for

- Dual-path “migrate old state to new” in app code for a feature that only exists on this branch
- Several migration files in the branch diff that together are one schema change (renames, add-then-change, add-then-drop)
- Data backfill scripts or dual Zod shapes whose only consumer is the in-PR old format
- Comments like “backwards compatible” / “during migration” with no production writer of the old shape

## Search (give to `Explore`)

```bash
git diff --name-status <base>...HEAD -- '*prisma/migrations*' '*drizzle*' '**/migrations/**'
rg -n -i -g '*.ts' -g '*.tsx' -g '*.sql' -e 'old format' -e 'backwards compatible' -e 'during migration' -e 'migrateOld' -e 'legacy'
```

List new migration directories vs `<base>`, old-to-new / dual-format code, and any evidence of deploy/apply.

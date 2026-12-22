---
name: prisma
description: >-
  FMC Prisma schema conventions: model, field and relation naming, renames, client regeneration,
  migrations. Use when editing or reviewing schema.prisma.
user-invocable: true
paths:
  - '**/schema.prisma'
  - '**/prisma/migrations/**'
---

# Prisma

Relation field names are Prisma Client API names, not database names. Database names belong in `@map` / `@@map`.

## Naming

- Models: PascalCase singular (`User`, `Region`, `QaConfig`).
- Fields: camelCase (`createdAt`, `maskBufferKm`).
- Foreign key scalars: `{name}Id` (`regionId`, `headerLogoId`).
- To-one relations: singular camelCase (`user User`, `contract RegionContract?`).
- To-many relations: the related model's name, camelCase and plural (`Note[]` → `notes`, `NoteComment[]` → `noteComments`).
- Several relations to the same model: role names (`projectRecordsAuthored`, `uploadsCreated`). Add `@relation("RoleName")` only when Prisma needs it to tell them apart; it does not name the client field.
- Join and assignment models: readable names (`categoryAssignments`, `navigationLinks`, `layerConfigs`).
- Never add PascalCase relation fields (`Membership`, `Note`, `LogEntry`). Existing ones (trassenscout has many): rename them when you touch them, not in bulk.

## Audit fields

- Give user-edited tables `createdBy` and `updatedBy` relations, each with its scalar (`createdById`, `updatedById`). The `*Id` is the stored column; the relation only serves joins (`include`, `.osmName`).
- For an audit trail beyond these two fields, use [`@explita/prisma-audit-log`](https://www.npmjs.com/package/@explita/prisma-audit-log) with audit context instead of a custom log table.

## Workflows

After a schema change, run `bun prisma generate` or the app's script.

Renaming a relation field needs no migration; it only changes `schema.prisma`. Regenerate the client, then grep the old name in `include`, `select`, `_count` and nested writes, fix the TypeScript, and run checks.

Squash undeployed migrations (several from one branch that never shipped) into one. tilda-geo and trassenscout share these script names:

1. Run `bun run migrate-compare`. It lists the migrations this branch adds vs `origin/main`.
2. Stop and ask unless the user confirms none of them ran on staging or production. Never squash applied migrations.
3. Delete those migration folders.
4. Reset the local DB with `bunx prisma migrate reset` (or the repo's db-pull/restore script). Otherwise Prisma reports drift.
5. Run `bun run migrate-create:1write --name <name>`, review the SQL, then run `bun run migrate-create:2format`.
6. Run `bun run migrate`, then `bun run check`.

## Related

- DB inspection: skill `tech-stack` → `references/postgres-mcp.md`
- Better Auth adapter: skill `tanstack-start-auth`
- Deploy gate before a squash during branch cleanup: skill `unslop-code` → `references/undeployed-wip.md`

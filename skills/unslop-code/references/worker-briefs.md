# Worker briefs (unslop-code)

Paste the Explore brief into `Explore` and the implementer brief into `implementer` (models: see [SKILL.md](../SKILL.md) → Models). Fill in `<base>`, the repo root and the skill name. Prepend this common block to every brief:

> Range: `<base>...HEAD` (merge-base), never `<base>` alone. Repo-wide `rg` is discovery only: intersect the hits with `git diff --name-only <base>...HEAD` and work the branch files first. Do not change public API or behavior silently. Stay inside this phase's scope. If the phase finds nothing, say so and make no commit. Implementers: commit this phase only, as one commit via skill `clean-commits`. Return instead of implementing: unclear behavior changes and the phase's ask items, each as a stand-alone question with context; optional, style or "maybe" items as **secondary**; decision-hierarchy items that need design as **decision-lift follow-ups**.

Explore briefs end with "Do not edit."

## Phase 1: TypeScript

- **Explore:** Run the Search in skill `unslop-code` → `references/typescript.md`. List extra return types, `as` casts, `else if` chains on a union, and `default:` in switches on unions.
- **Implementer:** Read skill `unslop-code` → `references/typescript.md` and apply it. Stay inside TypeScript, since Phase 2 (Zod) runs next and must not undo your work: no schemas, no `z.infer` aliases, no GeoJSON interfaces or hand-built `{ type: 'Point' as const, … }`. When the root fix is a runtime parse or a GeoJSON helper, keep the `as` with a why-keep. Report all why-keeps and mark those for Phase 2.

## Phase 2: Zod

- **Explore:** Run the Search in skill `unslop-code` → `references/zod-audit.md`. List runtime validation and hand-rolled type checks at boundaries (`JSON.parse`, `as SomeType` on unknown, `typeof` / `instanceof` guards, `process.env`) with file:line and whether the value is untrusted. Also list hand-written GeoJSON and the GeoJSON helpers and schemas the app already imports.
- **Implementer:** Read skill `unslop-code` → `references/zod-audit.md` and https://zod.dev/llms.txt, and apply them. Start from Phase 1's why-keeps. For each site, convert or write a one-line why-not. Reuse the app's existing GeoJSON helpers and schemas. Report conversions and why-nots.

## Phase 3: Re-exports

- **Explore:** Find pass-through re-exports. Mark each as a likely LLM shim (an old path re-exports a moved module) or an intentional barrel (package index, documented feature API). Also flag files that `import { foo }` from a sibling and then `export { foo }`.

  ```bash
  rg -n -g '*.ts' -g '*.tsx' -e 'export \{[^}]+\} from' -e 'export \* from'
  ```

- **Implementer:** Point every import at the real module and delete the shim. Keep only intentional public barrels. Ask if unsure.

## Phase 4: Legacy

- **Explore:** Note for each hit whether production data or URLs back the old path.

  ```bash
  rg -n -i -g '*.ts' -g '*.tsx' -g '*.md' -e 'legacy' -e 'migration' -e 'compat' -e 'deprecated' -e 'shim' -e 'backwards' -e 'old format' -e 'old path'
  ```

- **Implementer:** Question every legacy, migration or compat path and confirm it is required. New features need no migrations or legacy paths. Delete shims that exist only because an LLM was cautious. Keep on-disk session formats and URL contracts that other systems still send. Migration files and the deploy question belong to Phase 4b; do not keep PR-local extras here. Ask when dropping the old path could break existing users.

## Phase 4b: Undeployed WIP

- **Explore:** Run the Search in skill `unslop-code` → `references/undeployed-wip.md`. List new migration files, old-to-new or dual-format code, and any evidence of a deploy.
- **Implementer:** Read skill `unslop-code` → `references/undeployed-wip.md`; for squashing, skill `prisma`. Without a confirmed "not deployed", stop and propose the deploy question. Not deployed: squash the branch migrations into the fewest files for the final schema and delete old-to-new code. Deployed: keep applied migrations and drop only unused code dual-paths.

## Phase 5: Skill reviews

- **Explore (5a):** Read skill `tech-stack`. From `package.json` and usage, report: Router vs Start, maps, Zustand, Zod major, Query, nuqs, Redux, raw MapLibre. List stack deviations to fix.
- **Implementer (one spawn per skill):** Read skill `<name>` and the references that your findings touch. Review the branch changes against it and fix what does not match. Ask when a change is not a clear fix or improvement. Stay inside that skill's scope.

## Phase 6: Component location

- **Explore:** Run the Search in skill `unslop-code` → `references/component-location.md`. For each moved or added TSX, list its importers and whether its path matches the parent feature or `shared/`. Flag orphans, empty folders, stale barrels and UI defined in `routes/`.
- **Implementer:** Read skill `tanstack-start-conventions` → `references/app-structure.md` and skill `unslop-code` → `references/component-location.md`, and apply them. Placement only.

## Phase 7: Decision lift

- **Explore:** Read skill `unslop-code` → `references/decision-lift.md`. Walk the branch and obvious call sites for repeated decisions and wasted work. Group the findings by "could move to route / layout / parent".
- **Implementer:** Read skill `unslop-code` → `references/decision-lift.md`. Apply only obvious lifts (the parent already has the value; the leaf only repeats it).

## Phase 8: Semantic HTML

- **Explore:** Run the Search in skill `unslop-code` → `references/semantic-html.md`.
- **Implementer:** Read skill `unslop-code` → `references/semantic-html.md` and apply it. Change component families together and check each consuming page's outline.

## Phase 9: Leftover process

Spawn these only after the user answered "merge-ready".

- **Explore:** Run the Search in skill `unslop-code` → `references/leftover-process.md` and report each candidate's callers and reference count.
- **Implementer:** Read skill `unslop-code` → `references/leftover-process.md` and apply it.

## Phase 10: Text pass

- **Explore:** Run the Search in skill `unslop-code` → `references/text-pass.md`. Flag comments that restate code and JSDoc that only repeats the name.
- **Implementer:** Read skill `unslop-code` → `references/text-pass.md` and apply it to the branch's comments, JSDoc, markdown and user-facing strings.

## Verifier (after each phase that committed)

Confirm the commit matches the phase, no shims remain in its scope, and `bun run check` is green. Do not edit.

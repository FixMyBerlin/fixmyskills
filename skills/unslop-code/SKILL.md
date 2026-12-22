---
name: unslop-code
description: Clean up LLM leftovers on a branch in phases with Haiku workers, one commit per phase.
user-invocable: true
disable-model-invocation: true
argument-hint: '[base branch, default develop]'
---

# Unslop code

You orchestrate only: spawn subagents with the Agent tool. Do not edit, grep the tree or commit yourself.

**Goal:** a clean new state of the app, without the compatibility layers that refactors leave behind.

## Models

Workers are the agents from skill `model-policy-setup` and run on Haiku `high`, so pass no `model` or `effort` for them. If the Agent tool lists no `implementer`, model-policy is not installed. Then pass `model: haiku`, `effort: high` on every worker call, `Explore` included (the built-in one otherwise runs on the session model; this skill explicitly asks for that effort), and use `general-purpose` in place of `implementer` and `verifier` (verifier: no edits).

| Role               | Agent call                   |
| ------------------ | ---------------------------- |
| You (orchestrator) | Session model: **Opus 5.5**  |
| Search             | `subagent_type: Explore`     |
| Implementer        | `subagent_type: implementer` |
| Verifier           | `subagent_type: verifier`    |

Keep each worker brief small; split a phase by folder before it gets big. When a Haiku worker returns wrong or shallow work, re-run that one brief as `general-purpose`, `model: sonnet`, `effort: high` and say so in chat. A long run that did the work right needs no re-run. The rest of the model and effort policy is in the model-policy rule.

## How each phase runs

Each phase is its own unit: Explore → implementer → verifier → one commit via skill `clean-commits`. Never batch phases into one worker. A phase that finds nothing gets no commit. Copy the worker prompts from [references/worker-briefs.md](references/worker-briefs.md).

- `<base>` is `develop`, or `main` if that is the base. Always diff `<base>...HEAD` (three dots, from the merge-base). A two-dot diff also shows commits that landed on `<base>` after the branch started, and workers would then "clean up" code they never wrote.
- Each phase covers the branch diff plus repo-wide greps for its anti-patterns. Repo-wide greps are for discovery: intersect the hits with `git diff --name-only <base>...HEAD` and hand over the branch hits first. Off-branch hits are Secondary unless the phase says otherwise.
- If checks stay red after one fix attempt, revert the phase instead of patching further. Record it as a follow-up and move on. Never commit a red phase.

## Questions and lists

Workers propose questions; you ask them with AskUserQuestion. Ask when an edit would change runtime behavior, or when the answer unlocks a cleanup: deploy status (4b), colocate vs shared (6), a decision lift (7), merge-ready (9). Never ship a behavior change without asking.

Each question stands alone: name the file or route and what the code does today, the options with what each simplifies or costs, and why the answer is needed now.

You keep two running lists and implement neither in this run:

- **Secondary changes:** style, optional refactors, "maybe" items. Location, what the worker wanted, why it is not a clear fix.
- **Decision-lift follow-ups:** Phase 7 items that need design. Location, what is duplicated or decided too low, what would get simpler, why it is not a clear fix now.

## Preflight

1. Resolve `<base>` (`git remote show origin`, or the PR base) and confirm `git log --oneline <base>...HEAD` is not empty.
2. Confirm the working tree is clean. Uncommitted work is not yours to commit: ask whether to commit it first, stash it, or stop.
3. Post the current HEAD SHA in chat as the rollback point.
4. Run `bun run check` once to record the starting state. If it is already red, say so up front, so a later red is not blamed on this cleanup.

## Checklist

```
- [ ] Preflight: base resolved, tree clean, starting check state recorded
- [ ] Phase 1: TypeScript inference, `as` / `satisfies`, exhaustive switch
- [ ] Phase 2: Zod 4 runtime validation (incl. GeoJSON types and helpers)
- [ ] Phase 3: Pass-through re-exports
- [ ] Phase 4: Legacy / migration shims
- [ ] Phase 4b: Undeployed WIP (skip if no migrations / old-to-new)
- [ ] Phase 5a: tech-stack (stack audit + which later passes apply)
- [ ] Phase 5b: react-dev
- [ ] Phase 5c: react-map-gl (skip if no maps)
- [ ] Phase 5d: tanstack-router-conventions (skip if no Router)
- [ ] Phase 5e: zustand-state-management (skip if no Zustand)
- [ ] Phase 6: Component location (skip if no components/)
- [ ] Phase 7: Decision lift (skip if no app tree)
- [ ] Phase 8: Semantic HTML (skip if no UI TSX)
- [ ] Phase 9: Leftover process artifacts (skip if not merge-ready)
- [ ] Phase 10: text pass on comments, docs, and copy
- [ ] Secondary changes listed
- [ ] Decision-lift follow-ups listed
- [ ] Chat summary
```

## Phases

Each phase's rules, examples and search commands live in its reference file.

- **Phase 1: TypeScript** ([typescript.md](references/typescript.md)): delete return types and `as` casts the model added; prefer `satisfies` at `as` sites; `switch` on unions with no `default`. This phase runs first and stays inside TypeScript: no schemas, no GeoJSON rewrites. When the root fix is a parse, it leaves the `as` with a why-keep for Phase 2.
- **Phase 2: Zod 4** ([zod-audit.md](references/zod-audit.md)): validate untrusted input with Zod 4, schema'd from the data we know, not every case imaginable. Also owns GeoJSON types, parsing and construction helpers. Each site is converted or gets a one-line why-not. Starts from Phase 1's why-keeps.
- **Phase 3: Re-exports:** delete pass-through re-exports left after an LLM moved a symbol; every call site imports from the new module. Keep only intentional public barrels (a package `index.ts`, a feature facade documented as its API). If unsure, ask, then list as Secondary.

  ```ts
  import { foo } from './new-home'
  export { foo }
  export { foo } from './new-home'
  export * from './new-home'
  ```

- **Phase 4: Legacy:** question every `legacy`, `migration`, `compat`, `deprecated`, `shim`, dual-path or "old format" branch. A new feature needs no migrations or legacy paths. Delete an old path that exists only because the LLM was cautious. Ask when dropping it could break existing data or URLs; without a clear yes, list it as Secondary. Migration files and the deploy question belong to 4b.
- **Phase 4b: Undeployed WIP** ([undeployed-wip.md](references/undeployed-wip.md)): a never-deployed branch needs one schema step and no reader for an old format. Ask about deploy status unless it is obvious. How to squash: skill `prisma`. Skip when the branch adds no migrations and no old-to-new paths.
- **Phase 5: Skill reviews:** 5a loads skill `tech-stack`, confirms this app's stack, fixes clear deviations (nuqs on a TanStack app, raw `useEffect` fetch, MapLibre without `react-map-gl/maplibre`, Zod 3, Redux) and decides which of 5b–5e apply. Then one implementer and one commit per remaining skill:

  | Pass | Skill                         | Focus                                       |
  | ---- | ----------------------------- | ------------------------------------------- |
  | 5a   | `tech-stack`                  | Stack choice; no alternate tools            |
  | 5b   | `react-dev`                   | useEffect discipline, Compiler, typing      |
  | 5c   | `react-map-gl`                | Map events, not `useEffect` + `map.on()`    |
  | 5d   | `tanstack-router-conventions` | Search, loaders, URL state                  |
  | 5e   | `zustand-state-management`    | Store shape, selectors, no Query-in-Zustand |

- **Phase 6: Component location** ([component-location.md](references/component-location.md)): move files left where nobody would look. Colocating next to the parent and extracting as shared are both clean. Placement only, not a full Start review. Skip when the branch touches no `components/`.
- **Phase 7: Decision lift** ([decision-lift.md](references/decision-lift.md)): where do we do unnecessary work, and which decisions can move up so the code below gets simpler? Fix the obvious ones; list the rest as follow-ups. Skip when the repo has no app tree.
- **Phase 8: Semantic HTML** ([semantic-html.md](references/semantic-html.md)): native elements instead of generic `div`/`span` where the meaning is clear, consistent across component families, with a sound page outline. Not an a11y audit. Skip when the branch touches no UI TSX.
- **Phase 9: Leftover process artifacts** ([leftover-process.md](references/leftover-process.md)): ask first whether the PR should become merge-ready now. Only then delete unused scratch docs, one-off SQL and helper scripts. Otherwise record "Phase 9 skipped — not merge-ready".
- **Phase 10: Text pass** ([text-pass.md](references/text-pass.md)): rewrite or delete comments, JSDoc, markdown and user-facing strings in the branch. Runs last, after Phase 9's deletes. No code changes.

## End summary (chat)

1. **Phase 1 TypeScript:** return types removed; `as` removed or turned into `satisfies`; type annotations untouched; exhaustive `switch`; why-keeps handed to Phase 2
2. **Phase 2 Zod:** converted / why-not / skipped; GeoJSON types and helpers
3. **Phase 3 Re-exports:** removed shims; kept barrels (why)
4. **Phase 4 Legacy:** removed vs kept (why required)
5. **Phase 4b Undeployed WIP:** squashed / kept (deployed) / skipped / asked
6. **Phase 5 Skill reviews:** per skill: committed / skipped / asked
7. **Phase 6 Location:** moved / deleted leftovers / skipped / asked
8. **Phase 7 Decision lift:** obvious lifts; follow-ups; asked
9. **Phase 8 Semantic HTML:** families changed / skipped
10. **Phase 9 Leftover process:** cleaned / skipped — not merge-ready
11. **Phase 10 text pass:** comments/docs rewritten or deleted
12. **Commits:** SHAs + subjects
13. **Secondary changes:** the full list (or "none")
14. **Decision-lift follow-ups:** the full list (or "none")
15. **Follow-ups:** phases reverted and why, checks still red, open AskUserQuestion items

## Related

skill `model-policy-setup` · skill `clean-commits` · skill `tech-stack` · skill `react-dev` · skill `react-map-gl` · skill `tanstack-router-conventions` · skill `tanstack-start-conventions` · skill `zustand-state-management` · skill `prisma`

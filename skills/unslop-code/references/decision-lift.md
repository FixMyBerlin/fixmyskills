# Decision lift (unslop-code)

Phase 7. Central question: where are we doing unnecessary work, and which decisions can we take higher up so the code below gets simpler?

This is not a second Zod or legacy pass; earlier phases cover over-validation, shims and migration files. This phase looks at the remaining tree: a parent already knows the answer, but children still branch, re-narrow, re-fetch, or re-decide.

## What to look for

- The same variant / region / mode / auth / empty-state check repeated in several leaves
- Props that exist only to thread a decision the route or parent already made
- Optional-chaining forests or extra `if` because the type was not narrowed above
- Derived values recomputed in children instead of once at the source
- Dual render paths for one visual family
- Work that cannot change the result (dead branches after a parent guard)

## What to do with each finding

- **Very obvious** (the parent already has the value; the leaf only repeats it): fix in this phase.
- **Needs design** (API change, which layer owns the decision): do not guess. Add a decision-lift follow-up that someone can pick up and plan: location, what is duplicated or decided too low, what would get simpler above or below, and why it is not a clear fix now.
- **User or product choice** would change the split: propose a stand-alone question for the orchestrator.

Style, optional or "maybe" items that are not about the decision hierarchy stay Secondary.

## Search (give to `Explore`)

Walk the branch (and obvious call sites) for repeated decisions and wasted work. Group by “could move to route / layout / parent”. Do not edit.

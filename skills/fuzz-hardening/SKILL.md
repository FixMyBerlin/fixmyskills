---
name: fuzz-hardening
description: >-
  Harden an FMC Bun + TypeScript app with fast-check fuzz tests in Vitest: find untrusted input,
  write harnesses, fix crashes. Use for "fuzz", "harden", "property tests", server functions, API
  routes, search params, GeoJSON or upload parsing.
user-invocable: true
---

# Fuzz hardening

Throw generated, hostile input at code that reads untrusted data, until it handles the input or we find a bug. The user may not know fuzzing. Make the technical calls yourself, explain each in one sentence, and ask only where the answer changes the work.

## Decisions already made

Keep these unless the project breaks an assumption:

- **Technique**: property-based fuzzing with [fast-check](https://fast-check.dev) (`fast-check` + `@fast-check/vitest`, dev deps). JS is memory-safe, so the bugs are unhandled throws, 500s, wrong results, `NaN` and hangs. fast-check finds these and shrinks each failure to a minimal input.
- **Runner**: the existing Vitest setup. Files are `*.fuzz.test.ts` next to the code under test. The project's `test-run` script picks them up; `vitest run .fuzz.` runs only them.
- **Level**: call the function, Zod schema or handler directly, not over HTTP. Thousands of runs per second, no server, deterministic.
- **Runs**: `numRuns: 100` in every test run. A `test-fuzz` script runs `FUZZ_RUNS=20000`. PR CI stays fast; the deep run is opt-in.
- **Not used**: coverage-guided fuzzers (Jazzer.js, libFuzzer, AFL) need their own runner and do not fit Vitest/Bun. HTTP fuzzers like Schemathesis need an OpenAPI spec, which FMC apps lack.

Harness code, generators and the invariant catalog: [references/harness-patterns.md](references/harness-patterns.md). Load it at step 3.

## Workflow

```
- [ ] 1. Preflight: stack, test setup, existing fuzz files
- [ ] 2. Map attack surface → ranked target list
- [ ] 3. Write harnesses for the chosen targets (≤ 5 per run)
- [ ] 4. Run, triage, fix, pin regressions
- [ ] 5. Wire scripts + CI
- [ ] 6. Report
```

### 1. Preflight

Read `package.json` (scripts `test-run` / `check` / `check-ci` per skill `tech-stack` → `references/package-json-scripts.md`; deps `vitest`, `fast-check`, `zod`, `@prisma/client`, `@turf/*`), the Vitest config (`testTimeout`, path alias such as `@/`) and `.github/workflows/`. If `*.fuzz.test.ts` files exist, this is a follow-up run: extend them, do not duplicate.

If there is no Vitest, stop and tell the user. Offer to add it (one dev dep, `vitest.config.ts`, a `test-run` script). Do not fall back to `bun test`.

In monorepos (`app/`, `processing/`), work per package with its own `package.json`.

### 2. Map the attack surface

Search for these. Skip code that only renders UI or wraps a library without own logic.

- `createServerFn(...).validator(...)`, API routes (`server.handlers`): every request body is attacker-controlled.
- `routerSearch.parse` / `.stringify` (every FMC router has one), `validateSearch`: anyone can edit a URL. Parse errors break the page; round-trip bugs break links.
- Zod schemas with `.transform`, `.refine`, `.preprocess` or custom coercion: the schema may accept what its own code then chokes on.
- GeoJSON, coordinate and bbox parsing; Turf calls on user geometry; WASM geo functions: invalid rings, antimeridian, `NaN`, empty geometries.
- Upload and import parsing (CSV, GeoJSON files, OSM tags, `JSON.parse` on request or file data): arbitrary bytes from outside.
- `$queryRawUnsafe`, `$executeRawUnsafe`, `Prisma.raw`, template-built SQL, `ST_GeomFromGeoJSON`: injection, and PostGIS errors that surface as 500.
- Own pure utils (slug, normalize, date format/parse with `@date-fns/tz`, unit conversion): cheap round-trip and idempotence checks, DST edge cases.

Raw SQL that interpolates user data is a finding by itself. Fix it with parameters (`$queryRaw` tagged template, `Prisma.sql`) instead of fuzzing it.

Rank: _untrusted × own logic × blast radius_. Server input > URL input > file import > internal utils.

Ask once (AskUserQuestion, multi-select) with the top 3–6 targets, your recommendation first. Write each option for someone who has never heard of fuzzing: what it is, who can send input to it, what we will check. Use no invariant or generator terms. Example option:

> **Server function `updateNote`** (`notes.server.ts`) — takes the note form from any logged-in user. We check that garbage input never crashes it and that anything it accepts can be saved. Recommended.

With ≤ 3 targets that are all server-side input, skip the question: state the list and proceed.

### 3. Write harnesses

Install once: `bun add -d fast-check @fast-check/vitest`. Add the shared run-count helper from the reference, using the project's import style (alias or relative).

Per target, test only the one or two invariants from the catalog that fit. Every harness gets two generators:

- **Valid-shaped** input, built from the schema's fields so the schema accepts most of it. It finds logic bugs past validation.
- **Hostile** input (`fc.anything()`, broken JSON, wrong types). It must be rejected cleanly.

`fc.pre(...)` only skips the odd case. If the schema rejects most generated values, fast-check aborts with "too many pre-condition failures": fix the generator, not the limit.

If a target needs Postgres/PostGIS (raw SQL, `ST_*` on stored geometry), look for a test database (compose service, `DATABASE_URL` in the test env). If there is none, ask before adding one. Meanwhile fuzz the pure part, the input that would reach the database.

### 4. Run, triage, fix

```bash
bun vitest run .fuzz.                                          # project's Vitest, not bunx
FUZZ_RUNS=5000 bun vitest run .fuzz. --testTimeout=120000
```

Green at both run counts means the target is done. Report it as covered and move on. Do not add invariants or raise runs to force a finding.

For each failure, fast-check prints the shrunk counterexample with `seed` and `path`. Triage:

- **Crash, unhandled throw or 500 on hostile input**: bug. Fix it at the boundary (tighter schema, catch, return 4xx). No question.
- **Schema accepts, downstream throws or returns `NaN`/`Infinity`**: bug. Tighten the schema or harden the function. No question.
- **Round-trip mismatch, or a wrong result where the intent is obvious**: bug. Fix it.
- **Result looks wrong but the intent is unclear** (empty name, `-0`, lone surrogates, coordinates outside Germany): ask, with the exact input, the current output and the two plausible rules. Batch these into one question.
- **Harness is wrong** (impossible input, "too many pre-condition failures"): fix the generator, not the code, and say so in the report.
- **Timeout only at high `FUZZ_RUNS`**: not a bug; the property is slow, not stuck. Raise `--testTimeout` or lower that harness's `numRuns`. A real hang reproduces with one input at 100 runs.

After each fix, pin the shrunk input as a plain `it(...)` regression test in the same file (see reference). Never weaken an invariant to make a run pass.

If a target still produces new failures after three fix rounds, stop, list them, and ask whether to continue on it.

### 5. Wire scripts and CI

```json
// package.json; kebab-case, no ":" (skill `tech-stack` → `references/package-json-scripts.md`)
"test-fuzz": "FUZZ_RUNS=20000 vitest run .fuzz. --testTimeout=600000"
```

Leave `check` and `check-ci` alone: fuzz files already run inside `test-run` at 100 runs, so PR CI needs nothing new. Offer a weekly scheduled job that runs `bun run test-fuzz` (ask, default yes; template in the reference). A failing scheduled run prints the seed to replay locally.

### 6. Report

Short and plain, for someone new to fuzzing:

- Targets covered, the invariant per target, runs executed.
- Bugs found and fixed, one line each with the shrunk input.
- Open questions and skipped targets, with the reason.
- How to re-run (`bun run test-fuzz`) and how to replay a CI failure (seed, path).

Then hand off to skill `clean-commits` for checks and the commit (topic usually `Dev`, or the affected area when a user-visible bug was fixed).

## Out of scope

This skill covers input handling only:

- UI flows: skill `playwright-skill`.
- Dependency vulnerabilities: skill `review-dependabot`.
- GitHub Actions or Dockerfile hardening, auth and permission review: if you notice something serious, tell the user as separate work. Do not fix it here.

## Related

skill `tech-stack` | skill `tanstack-start-conventions` (server functions, API route validation) | skill `tanstack-router-conventions` (search serialization) | skill `rust-wasm-geo` (differential WASM vs Turf) | skill `prisma` | skill `clean-commits`

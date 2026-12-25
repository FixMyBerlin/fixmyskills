# fixmyskills

Shared [Claude Code skills](https://code.claude.com/docs/en/skills) for FixMyBerlin / FMC projects.

Repo-specific skills (e.g. tilda-geo processing, topic-docs, static datasets, local isolation) live in that project under `.claude/skills/`, not here. Those are on-demand playbooks — everyday coding conventions stay in the project’s `CLAUDE.md` / `AGENTS.md`.

## Skills catalog

Install one skill with `bunx skills add FixMyBerlin/fixmyskills --skill <name> -g -a claude-code -y`.

- [model-policy-setup](skills/model-policy-setup/): Once per machine: how the session picks subagent models — Haiku low to Opus high on the coding Pareto line — writes `~/.claude` rule and agents. Then `/model-policy-setup`.
- [docker-owner-setup](skills/docker-owner-setup/): Once per machine: sessions label the Docker containers and volumes they create with session id and purpose — writes a `~/.claude` rule. Then `/docker-owner-setup`.
- [new-project-setup](skills/new-project-setup/): Bootstrap a greenfield FMC repo — git, AGPL license, Bun tooling, two clean commits.
- [tech-stack](skills/tech-stack/): Default FMC stack for geo-heavy React SPAs — tooling, tsconfig, when to use sibling skills.
- [review-dependabot](skills/review-dependabot/): Review and merge Dependabot PRs — changelog triage, risk tiers, rebase merge.
- [nuqs](skills/nuqs/): URL query state — prefer TanStack `validateSearch`; nuqs for Next.js / shared libs.
- [playwright-skill](skills/playwright-skill/): TanStack Start E2E (TILDA patterns), smoke tests, stubbed auth, ad-hoc automation. Then `bun run setup` in the skill dir.
- [react-dev](skills/react-dev/): React 19 + TypeScript, Compiler, oxlint, useEffect discipline; FMC TanStack Start — not routing/server.
- [react-map-gl](skills/react-map-gl/): react-map-gl/maplibre — MapProvider, layers, URL viewport, tilda-geo patterns.
- [osm-pbfs](skills/osm-pbfs/): Once per machine: shared local OSM PBF cache — analyse OSM data from PBFs, not Overpass; symlink extracts, do not copy or re-download; update to the latest minute on demand.
- [tailwind-plus](skills/tailwind-plus/): Once per machine: local Tailwind Plus + Catalyst workspace (private repo) — copy markup instead of inventing it.
- [rust-wasm-geo](skills/rust-wasm-geo/): Rust/WASM geo — Turf vs WASM, crates, wasm-bindgen, Vite for FMC geo-heavy apps.
- [tanstack-router-conventions](skills/tanstack-router-conventions/): TanStack Router: validateSearch, pretty search URLs, loaders + Query, typed routes (SPA or Start).
- [tanstack-start-conventions](skills/tanstack-start-conventions/): TanStack Start: app layout, boundaries, server functions, SSR, API route validation (requires router skill).
- [tanstack-start-auth](skills/tanstack-start-auth/): Better Auth config + TanStack Start routes, sessions, cookies (FMC/TILDA).
- [tanstack-better-upload](skills/tanstack-better-upload/): Better Upload direct-to-S3 in TanStack Start; optional react-dropzone for multi-file UX.
- [zustand-state-management](skills/zustand-state-management/): Zustand v5 conventions: `*-store.ts` layout, custom hooks, atomic selectors.
- [prisma](skills/prisma/): Prisma schema naming (models, relations), legacy renames, migrate workflows.
- [fuzz-hardening](skills/fuzz-hardening/): Harden input handling with fast-check fuzz tests in Vitest — attack surface map, harnesses, regressions, CI.
- [clean-commits](skills/clean-commits/): Checks (`bun run check`), then tidy, squashed commits with FMC commit messages.
- [unslop-code](skills/unslop-code/): Orchestrated cleanup after LLM work: TS, Zod 4 + GeoJSON, shims, undeployed WIP, location, decision lift, semantic HTML, leftover process.
- [catch-up](skills/catch-up/): Bring an old worktree session up to date: rebase, check the idea still fits, commit state, open decisions, next step.
- [wrap-up](skills/wrap-up/): Wrap up any Claude Code session: chat, commits, review, docs, issue, clean up, archive; in a worktree it also lands the branch on `develop`/`main`.
- [user-changelog](skills/user-changelog/): Weekly end-user release notes from Git (German output in `docs/user-changelog.md`, SHA boundaries).
- [decision-log](skills/decision-log/): Record weighed decisions (algorithm, threshold, data source, model) in `docs/decisions/` of data science projects; a project opts in with `scripts/setup.sh`.
- [keystatic-astro](skills/keystatic-astro/): Keystatic + Astro Content Layer — CMS schemas, content collections, glob loaders, MDX blocks, fetched collections.
- [maproulette-tagfix](skills/maproulette-tagfix/): MapRoulette Tag Fix challenges — cooperativeWork GeoJSON, stable OSM external IDs, task_markdown, rebuilds.
- [touch-ipad-review](skills/touch-ipad-review/): Review and build React web apps for iPad, touch and an iOS app feel — touch targets, hover failures, Safari quirks, Tailwind fixes.

### Deprecated skills

Skills under [deprecated/](deprecated/) are archived and **not** installable. After an upstream removal, run `bunx skills update -g` (interactive) to be prompted to uninstall local copies — see [deprecated/README.md](deprecated/README.md).

## Install & update

FMC installs all skills from this repo **globally** (`-g`, into `~/.claude/skills/`), once per machine.

Uses the [Skills CLI](https://skills.sh) (`bunx skills`).

### Install

List available skills in this repo:

```bash
bunx skills add FixMyBerlin/fixmyskills --list
```

Install all skills:

```bash
bunx skills add FixMyBerlin/fixmyskills --skill '*' -g -a claude-code -y
```

Install one skill:

```bash
bunx skills add FixMyBerlin/fixmyskills --skill zustand-state-management -g -a claude-code -y
```

Install the TanStack stack skills:

```bash
bunx skills add FixMyBerlin/fixmyskills \
  --skill tanstack-router-conventions \
  --skill tanstack-start-conventions \
  --skill tanstack-start-auth \
  -g -a claude-code -y
```

`tanstack-router-conventions` alone is enough for a Router SPA. TILDA Geo keeps the full project-specific doc in `docs/TanStack-Start-App-Structure-And-Conventions.md`; use `tanstack-router-conventions` + `tanstack-start-conventions` for the portable summary.

Local development when this repo is a sibling of your project:

```bash
bunx skills add ../skills --skill react-dev -g -a claude-code -y
```

After install, run `bun run setup` inside `playwright-skill` if you use browser automation.

### Update

```bash
bunx skills update -g -y
```

After a skill is renamed or removed upstream, `bunx skills update -g -y` does not remove the old copy. Run `bunx skills update -g` once without `-y`, or `bunx skills remove <old-name> -g -y`, then add the new name. Current renames: `finish-work` → `clean-commits`, `model-policy` → `model-policy-setup`, `close-worktree` → `wrap-up`.

### Remove

The CLI command is `remove` (alias `rm`); `-g` removes from global scope:

```bash
bunx skills remove react-dev -g -y          # one skill
bunx skills remove skill1 skill2 -g -y      # several
bunx skills remove -g                       # interactive picker
```

### Machine-level setup

`model-policy-setup`, `docker-owner-setup`, `osm-pbfs` and `tailwind-plus` configure your machine rather than a project.

The two `-setup` skills copy rules into `~/.claude`. Installing or updating a skill does not do that: run `/model-policy-setup` and `/docker-owner-setup` once per machine, and again after their rule changed.

`osm-pbfs` and `tailwind-plus` check their folder first and walk you through setup if it is missing. Paths default to `~/Development/_osm-pbfs` and `~/Development/_tailwind`; override with `OSM_PBFS_DIR` / `TAILWIND_PLUS_DIR`. Ask Tobias for access to the private `tordans/tailwind-plus` repo.

## Development

This repo uses [Bun](https://bun.sh) (`packageManager` in `package.json`). Install tooling and hooks:

```bash
bun install
```

The model-policy ladder, with the benchmark values behind it and how to refresh it, is in [skills/model-policy-setup/README.md](skills/model-policy-setup/README.md).

Format markdown and `package.json` files:

```bash
bun run format
```

## License

AGPL-3.0 — see [LICENSE](LICENSE).

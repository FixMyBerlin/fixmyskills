---
name: new-project-setup
description: >-
  Bootstrap a new FMC repo: git, AGPL license, Bun tooling, two clean commits.
user-invocable: true
disable-model-invocation: true
argument-hint: '[project name]'
---

# New FMC project setup

This skill sets the order, the plan defaults and the two commits. The how-to lives in the linked skills. Skills are installed globally (see the repo README), so install none into the new repo.

## Plan

Ask for: project name, copyright holder, app type (TanStack Start by default, or TanStack Router SPA), and whether it has maps.

Present this plan and confirm every **ask** item before you start:

- `git init`: **do** when there is no `.git`; **skip** when the repo exists.
- AGPL-3.0 `LICENSE.md`: **do**. **Ask** for the copyright holder if unknown; it goes in the README only.
- Dev tooling via skill `tech-stack`: **do**; **skip** for an empty meta-repo.
- CI: **ask** whether to add it now or later.
- MCP: **report only**. It is user-scope (`claude mcp add --scope user`); do not install it.
- Skills `touch-ipad-review` and `unslop-code`: **report only**, as on-demand tools.

## Run order

1. `test -d .git || git init`
2. License: copy the AGPL-3.0 text verbatim from [tilda-geo LICENSE.md](https://github.com/FixMyBerlin/tilda-geo/blob/develop/LICENSE.md) and link it from the README. Commit 1 via skill `clean-commits`. There is no `package.json` yet, so skip `bun run check` and use only the message format.
3. Dev tooling: bunfig, oxc, dependabot, tsconfig, and vscode once `package.json` exists (skill `tech-stack`). Commit 2 via skill `clean-commits`.
4. Summary: skipped items, follow-ups, and the two commit SHAs.

Keep the two commits separate.

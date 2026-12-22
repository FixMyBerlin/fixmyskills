---
name: tailwind-plus
description: >-
  Copy UI markup from the local Tailwind Plus and Catalyst workspace instead of inventing it. Use
  when building Tailwind UI (forms, dropdowns, dialogs, tables, navbars, page sections) or when
  asked for Catalyst or Tailwind Plus.
user-invocable: true
---

# Tailwind Plus workspace

A private, licensed copy of Catalyst and the Tailwind Plus catalog lives on
disk. Look there before writing UI markup from scratch.

## First: find the workspace

```bash
TW_DIR="${TAILWIND_PLUS_DIR:-$HOME/Development/_tailwind}"; test -f "$TW_DIR/README.md" && echo "$TW_DIR"
```

No output → read [references/setup.md](references/setup.md) first.

Then read, in that folder, `README.md` (which folders are migrated, the
conventions) and `tailwindplus-components/README.md` (folder layout, file
variants).

## Rules

1. Prefer `v4/react-system.tsx` blocks (Ecommerce ships only `v4/react.tsx`)
   and `catalyst-ui-kit/typescript/`.
2. Copy class structure, then adapt to the project: its colors, button styles,
   router, and dark-mode policy.
3. FMC's licence covers copying and adapting components into our projects,
   open-source ones included; do not ask about it. Copy only the components
   the task needs, and never republish the kit or the catalog as a component
   library.
4. Never open `.tailwindplus-downloader-*.json`; they hold credentials.

---
name: tailwind-plus
description: >-
  Copy UI markup from the local Tailwind Plus and Catalyst workspace instead of inventing it. Use
  when building Tailwind UI (forms, dropdowns, dialogs, tables, navbars, page sections) or when
  asked for Catalyst or Tailwind Plus. Also for finding a reference UI or theme, such as an SPA with
  sidebar navigation, with a link to its live preview.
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

## Find a reference UI

1. A block or layout ("SPA with a navigation", "table with filters"): read
   `docs/index-blocks.md`. It goes from the need to the block.
2. A whole look, or a theme by name: read `docs/index-themes.md`.
3. Not in the selection: `grep -i "<term>" docs/block-links.tsv` lists every
   catalog block with its preview link.

Index files missing → update the workspace, see
[references/setup.md](references/setup.md).

Answer with two or three candidates. For each: the preview link to the block
itself, not only to the theme's home page; where to look when the link has no
`#` anchor; and the code path. `tailwindcss.com/plus` links need the user's
login, the theme demos do not.

`templates/` is local to the maintainer's machine. Code path missing → use the
demo for the look and a catalog block for the code.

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

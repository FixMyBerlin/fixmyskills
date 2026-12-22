# TanStack Start — Local runtime (Bun)

FMC Start apps run the Nitro server on Bun in production (`preset: bun`). Local `dev` / `start` / `preview` use Bun too, so SSR and server code do not silently run on Node.

General Bun install, `bun --bun` and `.nvmrc`: skill `tech-stack` → `references/bun-install.md`.

## Scripts

Force Bun for Vite and for the Nitro output; Vite's shebang would otherwise start Node:

```json
{
  "scripts": {
    "dev": "FORCE_COLOR=1 bun --bun vite dev --host 127.0.0.1 --port 4000",
    "build": "vite build",
    "start": "bun --bun .output/server/index.mjs",
    "preview": "NITRO_HOST=127.0.0.1 NITRO_PORT=4000 bun --bun .output/server/index.mjs"
  }
}
```

Monorepos that split Vite into a group step (tilda-geo): `dev:vite` uses `bun --bun vite dev …`; `preview` runs `.output/server/index.mjs` under Bun. Script names differ per repo; the rule is that the Nitro server entry runs with Bun.

## `.nvmrc` / Node still needed

Prisma and Playwright spawn Node. Keep `.nvmrc` and document `nvm use` in the app README. Vite and Nitro still use `bun --bun`.

---
name: tanstack-start-conventions
description: >-
  TanStack Start conventions for FMC: app layout, thin routes, client/server files, createServerFn,
  selective SSR, RSC, API route validation. Use when building or refactoring Start apps or server
  functions. Needs tanstack-router-conventions.
user-invocable: true
---

# TanStack Start conventions

Conventions for TanStack Start apps at FMC. Search params, pretty URLs, loaders with Query, form or `useMutation`, Router TypeScript and devtools are in skill `tanstack-router-conventions`; read it too. Auth and sessions are in skill `tanstack-start-auth`.

## References

- [app-structure.md](references/app-structure.md): `app/src` folders, thin routes, Layout/Page naming, tests.
- [client-server-boundaries.md](references/client-server-boundaries.md): `.server.ts` / `.functions.ts`, import protection, `beforeLoad` or `loader`, error logging.
- [server-functions.md](references/server-functions.md): `createServerFn`, validation, form submit, invalidation.
- [execution-model.md](references/execution-model.md): a loader or component touches DB, fs or secrets; bugs on client navigation.
- [selective-ssr.md](references/selective-ssr.md): route `ssr`, SSR and hydration bugs, Query dehydration.
- [params-search-api-routes.md](references/params-search-api-routes.md): API routes under `routes/api/` (path params, search, POST body).
- [server-components.md](references/server-components.md): experimental RSC (`renderServerComponent`, `createCompositeComponent`).
- [local-runtime.md](references/local-runtime.md): `bun --bun` for Vite and Nitro scripts.

## Rules

- **Server-only modules:** `*.server.ts`. Routes and components never import them, except `routes/api/` files and handler-only routes without a component. Exported callables use `createServerOnlyFn`.
- **Callable from the client:** `*.functions.ts` with `createServerFn`. Export names end in `Fn`.
- **Public server functions:** `public*.functions.ts`, without global auth middleware. Rate limits and token checks live in `.server.ts` (skill `tanstack-start-auth`).
- **API route files:** no `server-only` import marker. Server-only code runs inside handlers or comes from imports that tree-shaking removes from the client.
- **API search params:** no `validateSearch` on API routes. Parse `request.url` with Zod `safeParse` in `GET` and return a 400 JSON on failure.
- **SSR:** set `ssr` on every route. UI routes default to `true`, handler-only API routes use `false`, map-heavy UI uses `'data-only'`.
- **Local Bun runtime:** Vite `dev` and Nitro `start` / `preview` run with `bun --bun`.

## Quick decisions

- **`beforeLoad` or `loader`:** redirects, auth and light context go in `beforeLoad` (not middleware); data and Query priming go in `loader`. `beforeLoad` runs again on every navigation, including search-param changes. Hot routes (map viewport, layer toggles) therefore resolve redirect, auth and region in the `loader` and keep those params out of `loaderDeps` ([client-server-boundaries.md](references/client-server-boundaries.md)).
- **Loader or Query, form or mutation:** see skill `tanstack-router-conventions` → `references/router-and-query.md`. On Start, loaders and `mutationFn` call the `*Fn`; all server I/O goes through `createServerFn`.
- **`ssr`:** map or canvas UI that needs server auth or data → `'data-only'`. Handler-only API (`server.handlers`) → `false`. Fully client-first UI route → `false` (rare).
- **Server components:** experimental and opt-in; not the default data path.

Related skills: `tanstack-router-conventions` (required), `tanstack-start-auth`, `tech-stack` → bun-install, `zustand-state-management`, `nuqs` (URL state without the router), `unslop-code` Phase 6 → `references/component-location.md` (file placement after refactors).

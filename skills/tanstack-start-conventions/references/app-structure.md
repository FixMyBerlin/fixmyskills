# App structure (`src`)

The `app/src` layout of FMC TanStack Start apps. A repo's own `docs/` wins for project-specific paths. Stack rules (`.server.ts`, loaders, SSR): [client-server-boundaries.md](client-server-boundaries.md).

## Top-level folders

| Folder        | Purpose                                                                  |
| ------------- | ------------------------------------------------------------------------ |
| `components/` | All React/JSX — route files never define components                      |
| `routes/`     | Route definitions only (thin: `Route` config + single component import)  |
| `shared/`     | Isomorphic modules — Zod schemas, URL search, pure utils (no DB/secrets) |
| `server/`     | Server-only `*.server.ts`, `*.functions.ts`, `*QueryOptions.ts`          |
| `data/`       | Optional static assets (GeoJSON, JSON, etc.)                             |

Root files such as `router.tsx` sit next to these. Use no top-level `lib/`; put code in `shared/`, `server/` or `components/shared/`.

## Root route and document shell

Copy from the real implementations: tilda-geo `app/src/routes/__root.tsx` + `app/src/components/layouts/LayoutRoot.tsx` ([GitHub](https://github.com/FixMyBerlin/tilda-geo/tree/main/app/src)); Trassenscout `src/routes/__root.tsx` (+ `components/shared/layouts/`).

The route file owns router config; `LayoutRoot` owns `<html>` / `<body>` / providers / `<Outlet />` / `<HeadContent />` / `<Scripts />`. App chrome (header, footer, devtools) lives in `LayoutRoot` or child layouts, not in `__root.tsx`.

`routes/__root.tsx`:

- `createRootRouteWithContext<{ queryClient: QueryClient }>()` with `ssr: true`.
- `beforeLoad`: trailing-slash redirect (`trailingSlash: 'never'`; keep search + hash). Trassenscout also calls `endpointAuth.public(...)` here.
- `head()`: default meta/links (inline `APP_META` in tilda-geo, `resolveRootHead(matches)` in Trassenscout for 404 metadata). Child routes override via their own `head()`. Map-heavy apps add `viewport-fit=cover`.
- `component: LayoutRoot`: one import, no inline `<html>` in the route file.

FMC defaults:

- **`lang`**: `de` for FixMyBerlin public apps.
- **CSS**: the global stylesheet, imported in root `head()` via `?url` (path under `components/layouts/`).
- **Query**: `useRouteContext({ from: '__root__' })` returns the same `queryClient` as the router context.
- **`<Scripts />`**: at the end of `<body>`.
- **`suppressHydrationWarning`**: on `<body>` when needed (tilda-geo map routes).
- **Portal root**: Trassenscout puts `<div id="headlessui-portal-root" />` before `<Scripts />` (Headless UI).

## `components/` folder standards

- **`layouts/`**: all `Layout*.tsx` route shells and the shared chrome (Header, Footer, `global.css`, assets).
- **`pages/`**: `Page*.tsx` for the `_pages` route group (legal, docs, settings, …).
- **`home/`**: `Page*.tsx` for the `_home` route group.
- **`<domain>/`**: feature pages (`regionen/`, `admin/`, …), `Page*.tsx` only. Their layouts stay in `layouts/`.
- **`shared/`**: reusable UI, providers, hooks. No route layouts or document chrome.

Route files import layouts from `@/components/layouts/...` only. See `components/layouts/README.md` in apps that ship it for the layout tree.

## Routes: thin, no inline UI

- Route files export `createFileRoute` config: `beforeLoad`, `loader`, `head`, `component`.
- `component` is always one import from `@/components/...`. Route files define no components.
- Route files call server logic only via server functions in `loader` / `beforeLoad` ([client-server-boundaries.md](client-server-boundaries.md)).

## Components: Layout vs Page

- **Layouts:** `Layout*.tsx` in **`components/layouts/`** — route shell, providers, outlet for child page. `LayoutRoot` is the document shell (`html`/`body`, app header/footer). Devtools: `tanstack-router-conventions` → `references/devtools.md`.
- **Pages:** `Page*.tsx` — actual screen content, colocated with the feature domain (`components/pages/`, `components/regionen/`, …).
- Route groups use `_segment`, while `components/` uses a readable folder name (e.g. route `_pages` → `components/pages/` for pages, `components/layouts/LayoutPages.tsx` for the layout).

## Server folder per domain

Under `server/<domain>/`:

- `queries/*.server.ts` — read paths
- `mutations/*.server.ts` — writes
- `*.inputSchemas.ts` — server-only validation extensions (may import from `shared/<domain>/schemas`)
- `<domain>.functions.ts` — `createServerFn` exports consumed by routes/components

Domain Zod and URL search schemas live in `shared/<domain>/` (or `shared/<topic>/` for cross-cutting helpers). See [client-server-boundaries.md](client-server-boundaries.md).

## URL state and client state

- Search params follow skill `tanstack-router-conventions`, including where search schemas live. TanStack Router apps use no nuqs.
- API routes have no `validateSearch` ([params-search-api-routes.md](params-search-api-routes.md)).
- Put search hooks that wrap `Route.useSearch()` + `navigate({ search })` under `components/`.
- Client state: one `{domain}-store.ts` per concern, next to the feature, exporting custom hooks only (skill `zustand-state-management`).

## Route file naming

- **Folders** for major groups (`admin/`, `api/`, feature areas).
- **Dot notation** for flat lists: `api/export.$id.ts`, `admin/items.$id.edit.tsx`.

## Tests

- Unit and integration: `*.test.ts` / `*.test.tsx` next to the source; Vitest runs from the app root.
- E2E: `tests/*.spec.ts` (Playwright) at app level.
- In a monorepo, processing and backend tests stay in their own package.

## Emails (optional)

With React Email: `src/emails/` with templates; shared pieces in `_templates/` / `_utils/` (underscore prefix so preview tools skip them).

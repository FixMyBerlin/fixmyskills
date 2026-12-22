# TanStack Start — Selective SSR

Route `ssr` rules for all FMC Start apps, plus Query dehydration. Loader and Query conventions: skill `tanstack-router-conventions` → `references/router-and-query.md`.

Upstream: [Selective SSR](https://tanstack.com/start/latest/docs/framework/react/guide/selective-ssr) · [Router Query integration](https://tanstack.com/router/latest/docs/integrations/query)

## What controls what

- **Route `ssr` (`true` / `'data-only'` / `false`):** whether the component renders on the server and whether `beforeLoad` / `loader` run there.
- **`@tanstack/react-router-ssr-query`:** how QueryClient state is dehydrated, streamed and hydrated. Use both together.

## Route defaults

Set `ssr` on every route; never rely on the implicit default.

- **`ssr: true`:** the default; full SSR.
- **`ssr: 'data-only'`:** the UI is mainly browser-only (map, canvas), but `beforeLoad` / `loader` should still run on the server for redirects, auth and data.
- **`ssr: false`:** rendering and data loading are client-only on first load. Also for handler-only API routes.

## API routes (`server.handlers`)

Handler-only route files (no `component`: REST, webhooks, Better Auth, uploads, exports; usually `src/routes/api/**`, in TILDA also flat `api/*.ts`) set `ssr: false`. It shows that the route is outside the React SSR pipeline and prevents an accidental server `beforeLoad` / `loader`. `server.handlers` still run on the server. When you touch an API-only route with `ssr: true`, change it to `false`.

## Map-heavy route with `data-only`

TILDA `/regionen/$regionSlug` uses `ssr: 'data-only'`. The UI is MapLibre and canvas, but the server still normalizes redirects, sets auth context and primes the cache with `ensureQueryData(...)`. `@tanstack/react-router-ssr-query` dehydrates and hydrates that cache.

## Operational notes

- Keep `setupRouterSsrQueryIntegration(...)` in `router.tsx`.
- Set selective SSR on leaf routes, not on broad parents, unless all children should inherit it.
- Inheritance only gets stricter (`true` → `'data-only'` → `false`), so `ssr: true` on parents is safe; a child cannot be less strict than its parent ([docs](https://tanstack.com/start/latest/docs/framework/react/guide/selective-ssr#inheritance)).
- Give data-only routes a useful `pendingComponent`. The server renders it as the fallback for the first matching non-SSR route.

## Server Components + selective SSR

With experimental RSC, pick `ssr` by where the RSC is fetched and rendered:

- **`ssr: 'data-only'`** — loader fetches RSC on the server; route component renders on the client (browser APIs, map shells). Typical FMC map-heavy pattern.
- **`ssr: false`** — loader itself needs browser APIs (e.g. `localStorage`) before creating the RSC.

RSC FMC conventions and official doc links: [server-components.md](server-components.md). Setup, helpers, slots, caching: [TanStack Start Server Components](https://tanstack.com/start/latest/docs/framework/react/guide/server-components).

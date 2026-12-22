# TanStack Start - Client vs. Server Boundaries

How server-only and client-only code stay in the right bundles: file naming, import protection, `beforeLoad` vs `loader`.

**Related:** [execution-model.md](execution-model.md) · [server-functions.md](server-functions.md) · [selective-ssr.md](selective-ssr.md) · Official: [TanStack Start](https://tanstack.com/start/), [Import Protection](https://tanstack.com/start/latest/docs/framework/react/guide/import-protection)

## Filename conventions

`/server` holds all server-only modules and server function handlers.

### `/server/*.server.ts` - server-only modules

- Use `@tanstack/react-start/server` APIs (`getRequestHeaders()`, `getRequest()`, `setCookie()`), the DB, or other server-only APIs.
- Route files and components never import them. Two exceptions: API route files under `routes/api/`, and handler-only routes outside it (route files exporting only server handlers and no component, e.g. tilda-geo `src/routes/mcp.ts`). Both may statically import `*.server.ts` modules used only inside handlers.
- Every exported callable uses `createServerOnlyFn`, never `createServerFn`.
- Use no `import '@tanstack/react-start/server-only'`.

### API routes and handler-only routes - no server-only marker

`routeTree.gen.ts` imports every route file, so route modules (including `routes/api/*`) load in the client bundle. A server-only marker there makes import protection fail the **build**. `server.handlers` still run only on the server. Keep these files free of the marker and import server-only code only where the bundler tree-shakes it (used only inside the handler), or import it inside the handler.

Add no broad `importProtection.ignoreImporters` (e.g. `['**/routes/**', '**/server/**']`) to the Vite config. The plugin checks after tree-shaking, so it does not report imports used only in handler code. API routes, handler-only routes and `*.functions.ts` import such `*.server.ts` modules without overrides.

### `/server/*.functions.ts` - client-callable server fns

Files that export `createServerFn` for routes and components. Not `*.server.ts`, because the client cannot import those, and not `*.client.ts`, because they run in both environments.

- **Names:** every `createServerFn` / `createServerOnlyFn` is named `functionNameFn` (e.g. `getRegionPageLoaderFn`).
- **Public (unauthenticated):** `public*.functions.ts` (e.g. `publicSurveys.functions.ts`). No auth middleware; no `requireAuth` unless the handler validates a public token/session pair. See skill `tanstack-start-auth` → `references/auth.md`.

### `routes/` is routes only

No `-` prefixed helpers. Query options: `server/<domain>/queries/` or `*QueryOptions.ts` in the domain folder. Search schemas: `shared/<domain>/searchSchemas.ts` or `shared/routing/` (shared), inline `const` in the route file (route-only). Routes and components may import `searchSchemas.ts`, never `*.server.ts`.

## Route files: no server-only code

Route files call server functions in `loader` / `beforeLoad`. They do not import `getRequestHeaders` or the DB, except API route files, whose handlers run on the server. They may call several server functions, redirect, or `fetch` external APIs.

## `beforeLoad` vs `loader`

- **`beforeLoad`:** redirects (URL normalization, auth redirect), auth/authorization, route context (e.g. `isAuthorized`, `region`). Keep it light.
- **`loader`:** page data and cache priming; may use `context` from `beforeLoad`. Query-backed data: `tanstack-router-conventions` → `references/router-and-query.md`; otherwise return serializable data for `useLoaderData()` (e.g. admin pages).

### `beforeLoad` re-runs on every navigation

`loaderDeps` does not gate `beforeLoad`. It runs again on every navigation to the route, including changes to search params only (map pan writing `?map=`, layer toggle, feature selection). The `loader` re-runs only when `loaderDeps` or path params change ([docs](https://tanstack.com/router/latest/docs/framework/react/guide/data-loading#using-loaderdeps-to-access-search-params)). Map URL format: `tanstack-router-conventions` → `references/map-search-param.md`.

A server round-trip in `beforeLoad` therefore runs on every search-param change. Client-only interactions become server requests, and a spurious redirect can flash `pendingComponent` or remount the map.

Rule for hot routes (map pages, any client-only search state): resolve redirect, auth and region in the `loader`, and keep client-only params out of `loaderDeps`. The loader then runs on entry, on path changes and for listed params (e.g. `qa`), not on pans or toggles. `pendingComponent` and any `useRouterState` / `useRouteContext` reader take `region` from `loaderData`, not from `beforeLoad` context. Reference: `routes/regionen/$regionSlug/route.tsx` in tilda-geo. Ordinary routes keep the light `beforeLoad` default.

Route redirects and layout auth use `beforeLoad`, not request middleware; pathless layout routes show which URLs are open and which are protected. Function middleware (`createMiddleware({ type: 'function' })`) does not replace layout `beforeLoad`. Details: skill `tanstack-start-auth` → `references/auth.md` and `references/endpoint-auth-lint.md`. API handlers and server modules that need the current user pass the request headers to the session helpers.

## Error handling

Set a router `defaultErrorComponent` and override `errorComponent` per route for domain messages. A root React Error Boundary catches render errors.

Log through `createIsomorphicFn()` with `.server()` / `.client()` branches, so logs start with `[SERVER ERROR]` / `[CLIENT ERROR]`. Call it in `componentDidCatch` and in route error components. See [Error Boundaries](https://tanstack.com/start/latest/docs/framework/react/guide/error-boundaries).

---
name: tanstack-router-conventions
description: >-
  TanStack Router conventions for FMC: validateSearch with Zod, clean search URLs, map=zoom/lat/lng,
  loaders with React Query, typed links, mutations. Use for routes, search params or loaders in a
  Router SPA or Start app.
user-invocable: true
---

# TanStack Router conventions

Conventions for TanStack Router apps: a Vite SPA or the router layer of TanStack Start. Start-only topics (`createServerFn`, `.server.ts` / `.functions.ts`, selective SSR, RSC, API `server.handlers`) are in skill `tanstack-start-conventions`. Auth in `beforeLoad` is in skill `tanstack-start-auth`.

## References

- [router-search-serialization.md](references/router-search-serialization.md): `parseSearch` / `stringifySearch` in `router.tsx`, share URLs, per-param encodings, jsurl, `updateSearch`.
- [map-search-param.md](references/map-search-param.md): the `?map=zoom/lat/lng` viewport param.
- [params-search-ui-routes.md](references/params-search-ui-routes.md): Zod `validateSearch` and path params on UI routes.
- [router-and-query.md](references/router-and-query.md): loaders, Query options, derived data, mutations, router defaults.
- [router-typescript.md](references/router-typescript.md): typed hooks, `getRouteApi`, `Register`.
- [devtools.md](references/devtools.md): the TanStack devtools panel.

## Rules

- **Validation:** Zod 4 for path params and UI search. Export the search schema when code outside the route uses it. Take types from `Route.useSearch()`; write no casts.
- **Search URLs:** `router.tsx` sets `parseSearch` + `stringifySearch` (pretty JSON) and `trailingSlash: 'never'`. The root route redirects trailing slashes.
- **Map URL:** `?map=zoom/lat/lng` through the shared `parseMapParam` / `serializeMapParam`. Never `encodeURIComponent` the value.
- **jsurl:** only for large nested objects, through `jsurlParse` / `jurlStringify`.
- **Query-backed UI:** the loader primes the cache; the component reads with `useQuery` / `useSuspenseQuery`, not with `useLoaderData` alone.
- **Devtools:** `TanStackAppDevtools` in `components/shared/devtools/`.

## Quick decisions

- **Loader or Query:** data that is shared, invalidated or used on several routes → `*QueryOptions` + `ensureQueryData` in the loader + `useSuspenseQuery`. Data for one page → loader return + `useLoaderData`.
- **Joining several queries:** prefer a join on the server or API. Otherwise compose in a wrapper hook ([derived data](references/router-and-query.md#derived--combined-query-data)).
- **Search writes:** `replace: true` for filters, toggles and viewport. `undefined` clears a key. Write through a route-local `updateSearch` wrapper.
- **Form or mutation:** non-form actions → `useMutation`. Form submits → TanStack Form `onSubmit` ([mutations](references/router-and-query.md#client-mutations)).

Related skills: `tanstack-start-conventions` (Start, SSR, server), `tanstack-start-auth` (sessions), `zustand-state-management` (client state), `nuqs` (URL state without the router), `react-dev` (React and TypeScript), `react-map-gl` (map component and URL sync).

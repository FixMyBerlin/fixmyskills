---
name: tanstack-start-auth
description: >-
  Better Auth on TanStack Start: config, plugins, sessions, cookies, OAuth sign-in, FMC route and
  API protection. Use for auth.server.ts, sign-in flows or secured routes.
user-invocable: true
---

# TanStack Start + Better Auth

Better Auth configuration and its TanStack Start wiring in FMC apps (TILDA, Trassenscout).

## References

- [auth.md](references/auth.md): file layout, auth route, cookies, session helpers, sign-in, where to enforce auth, API keys.
- [endpoint-auth-lint.md](references/endpoint-auth-lint.md): the Oxlint rules that make auth the first statement of every boundary (Trassenscout).
- [better-auth-config.md](references/better-auth-config.md): `betterAuth()` options, CLI, sessions, plugins, gotchas.

Upstream docs: [better-auth.com/docs](https://better-auth.com/docs) · [llms.txt](https://better-auth.com/llms.txt)

## Rules

1. Session helpers take `headers: Headers` from the current request.
2. Route `beforeLoad` reads the session through a server function that calls `getRequestHeaders()`. It never calls the DB or session helpers directly.
3. `tanstackStartCookies()` is the last plugin. After a `better-auth` upgrade, check the client bundle for leaks ([auth.md](references/auth.md)).
4. `/api/auth/$` and other handler-only API routes set `ssr: false` (skill `tanstack-start-conventions` → `references/selective-ssr.md`).
5. API routes check auth inside each handler, not in a route `beforeLoad`.
6. Admin and role checks bypass the cookie cache: `getSession({ query: { disableCookieCache: true } })`.
7. Compare API secrets with a timing-safe comparison.
8. Auth has two layers. `beforeLoad` handles route UX only. `endpointAuth` and guards protect the data. `beforeLoad` alone is never enough, because anyone can call a server function directly.
9. Guard routes with layout `beforeLoad`, not with auth middleware. Global auth middleware breaks the public RPCs (`public*.functions.ts`, `getSessionForRouteFn`).

## Quick patterns

```ts
// beforeLoad (via server fn)
await routeSessionFn({ data: location })

// API handler
const session = await endpointAuth.session(request.headers)

// Server function
const headers = getRequestHeaders()
await endpointAuth.admin(headers)
```

## Setup

1. `betterAuth()` in `auth.server.ts` (Prisma or Drizzle adapter, plugins).
2. `createAuthClient()` with the matching client plugins.
3. `/api/auth/$` → `auth.handler(request)`; cookies through the `tanstackStartCookies()` plugin.
4. `session.server.ts` helpers that take `Headers`.
5. Run the CLI `migrate` / `generate` after plugin changes ([better-auth-config.md](references/better-auth-config.md)).

Related skills: `tanstack-start-conventions` (file boundaries, SSR), `tanstack-router-conventions` (search, loaders), `playwright-skill` (E2E with stubbed auth).

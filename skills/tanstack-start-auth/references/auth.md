# Auth in TanStack Start (Better Auth)

Auth route, cookies, session helpers and protection patterns. `betterAuth({ ... })` options, plugins and DB adapters: [better-auth-config.md](better-auth-config.md).

## File layout

- **Server config**: `src/server/auth/auth.server.ts`
- **Session helpers**: `src/server/auth/session.server.ts`
- **Server functions for routes**: `src/server/auth/auth.functions.ts`
- **Client**: `src/components/shared/auth/auth-client.ts` (or `src/lib/auth-client.ts`)
- **Auth API route**: `src/routes/api/auth.$.ts`
- **Sign-in entry**: `src/routes/api/sign-in.<provider>.ts`

## Handler and cookies

```ts
// auth.server.ts
import { tanstackStartCookies } from 'better-auth/tanstack-start'

export const auth = betterAuth({
  ...options,
  plugins: [...appPlugins, tanstackStartCookies()], // must be last; Better Auth warns otherwise
})
```

```ts
// src/routes/api/auth.$.ts
import { createFileRoute } from '@tanstack/react-router'
import { auth } from '@/server/auth/auth.server'

export const Route = createFileRoute('/api/auth/$')({
  ssr: false,
  server: {
    handlers: {
      GET: ({ request }) => auth.handler(request),
      POST: ({ request }) => auth.handler(request),
    },
  },
})
```

Client-bundle leak check: depending on the Better Auth version, the plugin imports `@tanstack/react-start/server` dynamically (server only) or statically (leaks into the client). After every Better Auth upgrade, build and search the client chunks:

```bash
grep -lE 'react-start/server|prisma' .output/public/assets/*.js # also grep other server-only markers
```

If a leak returns, forward the cookies by hand in a `*.server.ts` handler.

## Session helpers

```ts
export async function getSession(headers: Headers) {
  return auth.api.getSession({ headers })
}

// for admin and role checks while session.cookieCache is on
export async function getFreshSession(headers: Headers) {
  return auth.api.getSession({ headers, query: { disableCookieCache: true } })
}
```

Pass headers from `getRequestHeaders()` or `request.headers`. Wrap these in `getAppSession`, `requireAuth`, `requireAdmin`, which return the app's session shape (user id, role, …).

## Sign-in and OAuth

- The user-facing sign-in is its own route, e.g. `/api/sign-in/osm`, with a `callbackURL` search param: `redirect({ to: '/api/sign-in/osm', search: { callbackURL: location.href } })`.
- Providers often use `genericOAuth` + `genericOAuthClient` instead of `socialProviders`.
- Set `onAPIError.errorURL` in `betterAuth` so OAuth errors land on an app page, not the default HTML at `/api/auth/error`.
- Reject `callbackURL` values that start with `/api/auth`, `/api/sign-in` or an error route.
- Client plugins match the server: `genericOAuthClient`, `customSessionClient`, `inferAdditionalFields<typeof auth>()`.

## Where to enforce auth

Auth has two layers, and each needs its own check:

- **Route UX** (redirects, guest-only pages, layout gates): `beforeLoad` on parent layout routes, through route server functions. It does not protect `createServerFn` calls, because a client can POST to any server function without visiting the route.
- **Data boundary** (private reads and writes, API handlers): `endpointAuth.*` or guards in `*.server.ts` and API handlers. This is the actual enforcement.

### Route UX: `beforeLoad`

- Put auth in layout `beforeLoad`. Use no request middleware, pathname allowlists or function middleware for route auth.
- Open routes stay open: they sit outside the auth layouts (e.g. `_content`, public survey layouts) or use a guest-only `beforeLoad`.
- Redirect: a server function in `beforeLoad` → `throw redirect({ to: signInUrl, search: { callbackURL } })`.
- Soft gate: `beforeLoad` returns `isAuthorized`; the page or loader branches on it.
- `beforeLoad` calls server functions that call `getRequestHeaders()` and the session helpers (skill `tanstack-start-conventions` → client-server-boundaries).
- Optionally return `{ session }` from `beforeLoad` and extend `RouterContext`, so child routes get a typed session without fetching again.

Trassenscout's route server functions are `routeSessionFn`, `routeAdminFn` and `routeProjectFn` in `src/server/auth/auth.functions.ts`.

### Data boundary: server functions and API handlers

- The first statement is `endpointAuth.session(headers)`, `endpointAuth.admin(headers)`, `endpointAuth.projectRole(...)` or a project guard in `*.server.ts`.
- Check access with `auth.api.getSession({ headers })` on the server, never with the client's `useSession()`.
- API routes check auth inside each handler.
- Trassenscout lints that the first statement is this auth decision ([endpoint-auth-lint.md](endpoint-auth-lint.md)).

### Public server functions

Unauthenticated RPCs live in `public*.functions.ts` files (e.g. `publicSurveys.functions.ts`, `publicInvite.functions.ts`). Their logic in `public*.server.ts` or `.server.ts` validates tokens and rate-limits. They get no auth middleware. The same holds for `getSessionForRouteFn`, which returns `null` when logged out.

## Typical protection

- **Public home**: optional redirect. `beforeLoad` reads the post-sign-in cookie; no auth required.
- **Admin layout**: admin only. Parent `beforeLoad` with `getFreshSession` / `getIsAdminFn`.
- **Resource page**: public plus member view. `beforeLoad` puts `isAuthorized` in context.
- **API routes**: per handler. `endpointAuth.session(request.headers)` or an API key; no route `beforeLoad`.

## API keys

Some automation endpoints accept a session or a shared API key.

- Compare with `crypto.timingSafeEqual` on equal-length buffers.
- Read the key from a header (`Authorization: Bearer …` or `x-api-key`), never from the query string, because query strings end up in server and proxy logs.
- A valid key allows the request; otherwise the session and role rules apply.

## Checklist

- [ ] New admin page under `/admin` → parent layout `beforeLoad`, if one exists
- [ ] New protected nested route → inherits the parent `beforeLoad` and context
- [ ] New session API route → `endpointAuth.session` / `endpointAuth.admin` in the handler
- [ ] New script API route → timing-safe API key, then session fallback
- [ ] New protected server function → `endpointAuth.*` or a guard in `*.server.ts`
- [ ] New public server function → `public*.functions.ts`; token validation and rate limits in `.server.ts`
- [ ] Code that reads or writes private data → checks auth at the data boundary, even under a route with `beforeLoad`
- [ ] Redirect cookie names match the auth config
- [ ] E2E tests stub session cookies (skill `playwright-skill`, tilda-geo `app/tests/`)
- [ ] A new `src/start.ts` adds `createCsrfMiddleware()`; without it the automatic CSRF protection is gone

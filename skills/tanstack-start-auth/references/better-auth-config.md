# Better Auth configuration

FMC choices and version-sensitive facts for `betterAuth()` / `createAuthClient()`. TanStack Start mounting, cookies and route protection: [auth.md](auth.md). For the full API, read [better-auth.com/docs](https://better-auth.com/docs) or [llms.txt](https://better-auth.com/llms.txt); it changes between versions, so check it against the app's installed `better-auth`.

## Setup

```bash
bun add better-auth
# auth.server.ts with database + config; mount the handler (auth.md)
bunx @better-auth/cli@latest generate # Prisma/Drizzle schema; `migrate` for the built-in adapter
# check: GET /api/auth/ok → { "status": "ok" }
```

## Environment variables

Better Auth reads `BETTER_AUTH_SECRET` (at least 32 chars, `openssl rand -base64 32`) and `BETTER_AUTH_URL` (public origin). Set `secret` / `baseURL` in the config only when these are absent.

FMC apps (e.g. TILDA) often use app-specific names:

```ts
betterAuth({
  secret: process.env.SESSION_SECRET_KEY,
  baseURL: process.env.VITE_APP_ORIGIN,
})
```

## CLI

The CLI looks for `auth.ts` in `./`, `./lib`, `./utils` or `./src`; pass `--config` for another path. Run it again after adding or changing plugins.

```bash
bunx @better-auth/cli@latest migrate   # built-in adapter
bunx @better-auth/cli@latest generate  # Prisma/Drizzle schema
bunx @better-auth/cli mcp --claude-code # docs MCP for Claude Code
```

## Database

The config uses adapter model names, not SQL table names. Prisma model `User` on table `users` → `modelName: "user"`.

## Sessions

Where sessions live:

1. With `secondaryStorage`, sessions go there by default, not to the DB.
2. `session.storeSessionInDatabase: true` also writes them to the DB.
3. With no DB and `cookieCache`, sessions are stateless cookies.

Cookie cache strategies: `compact` (default), `jwt`, `jwe`. The cookie cache omits custom session fields; they are fetched again on read.

Set `session.cookieCache.maxAge` for the cache lifetime. Bumping `session.cookieCache.version` invalidates all cached sessions.

With `cookieCache` on, admin and role gates call `auth.api.getSession({ headers, query: { disableCookieCache: true } })`, so a stale cache cannot grant access.

## Users and accounts

- Registration requires `email` and `name`. Map other column names with `user.fields`.
- OAuth-only apps often set `account.accountLinking.requireLocalEmailVerified: false`.
- OAuth-only apps do not turn on global `requireEmailVerification` for sign-in. They use verification only to set `emailVerified` and to drive UI.
- Change-email mails the current address first, then the new one.

## Security

Keep `disableCSRFCheck` and `disableOriginCheck` off. `trustedOrigins` is the CSRF allow-list; a missing origin is a frequent cause of OAuth and preview-domain failures. Behind a proxy, set `advanced.ipAddress.ipAddressHeaders`.

## Plugins

Import from subpaths for tree-shaking:

```ts
import { twoFactor } from 'better-auth/plugins/two-factor'
import { genericOAuth } from 'better-auth/plugins/generic-oauth'
// some plugins, e.g. customSession, still come from 'better-auth/plugins'; check the installed version
```

Mirror server plugins in `createAuthClient({ plugins: [...] })`, e.g. `genericOAuthClient`, `customSessionClient`, `inferAdditionalFields<typeof auth>()`.

Use the client SDK (`better-auth/react`) for browser sign-in. Use server `auth.api.*` where you control headers and cookies ([auth.md](auth.md)).

`customSession` callbacks may need type assertions for `user.additionalFields`.

Upstream: [TanStack Start integration](https://better-auth.com/docs/integrations/tanstack) · [Options reference](https://better-auth.com/docs/reference/options)

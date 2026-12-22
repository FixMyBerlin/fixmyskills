# Endpoint auth lint

Every server boundary makes its auth decision in its first non-empty statement. The statement says one of:

- the boundary requires a session, admin, project role or API key;
- the boundary is public, with a reason;
- auth is inherited or delegated, with a reason.

Missing auth then shows in review, and Oxlint can check it.

## Oxlint plugins

Wire the local ESLint-compatible rules as Oxlint `jsPlugins` in `oxlint.config.mjs`:

- `lint/plugins/require-endpoint-auth.mjs`: checks `src/routes/api/**/*.ts`, route `beforeLoad` and `src/server/**/*.server.ts`.
- `lint/plugins/no-auth-boundary-import.mjs`: blocks imports of low-level auth and session helpers outside `src/server/auth/`.
- `lint/utils/endpoint-auth-ast.mjs`: AST helper for `endpointAuth.*` and the allowed route auth functions.

For a new app, copy them from [trassenscout `lint/`](https://github.com/FixMyBerlin/trassenscout/tree/develop/lint). Base Oxlint setup: skill `tech-stack` → `references/oxc-config.md`.

The public API is `src/server/auth/endpointAuth.server.ts`:

```ts
await endpointAuth.session(headers)
await endpointAuth.admin(headers)
await endpointAuth.projectRole(headers, projectSlug, roles)
endpointAuth.apiKey(request)
endpointAuth.public('public survey submission with token validation') // reason: non-empty string literal
endpointAuth.inherited('auth enforced in serveProjectUploadObject') // reason: non-empty string literal
```

## Route auth

Layout `beforeLoad` starts with one of the route server functions from `src/server/auth/auth.functions.ts`. The lint helper allows exactly these:

- `routeGuestFn`
- `routeSessionFn`
- `routeAdminFn`
- `routeProjectFn`

They run the same session and project checks but throw TanStack `redirect(...)` for page UX. `endpointAuth.session(...)` and `endpointAuth.projectRole(...)` throw `AuthorizationError`, so they belong in API and server data boundaries, not in route redirects.

This pattern replaces middleware:

- route UX and redirects: layout `beforeLoad` + route server functions;
- data and API security: `endpointAuth.*` or a domain guard as the first statement;
- public RPCs: `public*.functions.ts` with `endpointAuth.public(...)` and token validation where needed.

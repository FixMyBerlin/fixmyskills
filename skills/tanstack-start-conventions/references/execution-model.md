# TanStack Start - Execution model

Loaders and components run on the server and the client. Upstream: [Execution model](https://tanstack.com/start/latest/docs/framework/react/guide/execution-model).

DB, filesystem, env secrets and server-only APIs live in a `createServerFn` (or a `createServerOnlyFn` in `*.server.ts`) that the loader calls. Never put them inline in a loader or component: that works during SSR and breaks on client navigation.

Route files and components import `*.functions.ts`, never `*.server.ts` ([client-server-boundaries.md](client-server-boundaries.md)).

For Query-backed data, use `useSuspenseQuery` with the same `*QueryOptions`, not `useLoaderData` (skill `tanstack-router-conventions` → `references/router-and-query.md`).

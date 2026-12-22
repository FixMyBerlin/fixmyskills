# TanStack Start: path params & search - API (server) routes

FMC Start apps validate with Zod 4; pin `zod@4.4.3`. UI routes (`validateSearch`, typed `Route.useSearch()`): skill `tanstack-router-conventions` → `references/params-search-ui-routes.md`.

Server route handlers receive only `request`, `params` and `context`. `GET` gets no validated `search` object.

App-internal reads and writes use `createServerFn` ([server-functions.md](server-functions.md)). API routes under `routes/api/` are for public REST, webhooks, third-party callbacks and Better Auth.

## Rules

- **Path params (`$segment`):** the same Zod `params.parse` as UI routes; read them in `GET: ({ params })`. A failing `params.parse` returns a framework error response, not your JSON. When callers need JSON errors for bad params, validate inside `GET` too.
- **Search (`?`):** no `validateSearch`. Its failures become framework responses, and the validated search does not reach `GET`. Validate `request.url` with Zod `safeParse` in `GET` and return a 400 yourself.
- **`ssr: false`** on every handler-only route ([selective-ssr.md](selective-ssr.md)).
- **POST (webhooks, uploads):** parse `await request.json()` with Zod in the handler.

Docs: [Server routes](https://tanstack.com/start/latest/docs/framework/react/guide/server-routes) · [Handler context](https://tanstack.com/start/latest/docs/framework/react/guide/server-routes#handler-context) · [Dynamic path params](https://tanstack.com/start/latest/docs/framework/react/guide/server-routes#dynamic-path-params)

```ts
import { createFileRoute } from '@tanstack/react-router'
import { z } from 'zod'

const exportParamsSchema = z.object({ itemId: z.coerce.number().int().positive() })

// Export when the route and `GET` both validate search.
export const exportSearchSchema = z.object({
  format: z.enum(['json', 'csv']).default('json'),
})

export const Route = createFileRoute('/api/items/$itemId/export')({
  ssr: false,
  params: { parse: (raw) => exportParamsSchema.parse(raw) },
  // no validateSearch here
  server: {
    handlers: {
      GET: async ({ request, params }) => {
        const { itemId } = params
        const rawSearch = Object.fromEntries(new URL(request.url).searchParams)
        const parsed = exportSearchSchema.safeParse(rawSearch)
        if (!parsed.success) {
          return Response.json({ error: z.flattenError(parsed.error) }, { status: 400 })
        }
        return Response.json({ itemId, format: parsed.data.format })
      },
    },
  },
})
```

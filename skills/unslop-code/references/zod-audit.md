# Zod 4 audit (unslop-code)

Phase 2. Start from the Phase 1 why-keeps whose root fix is a parse. Current Zod 4 APIs: [zod.dev/llms.txt](https://zod.dev/llms.txt). Router usage (`validateSearch`, no `zodValidator()`): skill `tanstack-router-conventions` → `params-search-ui-routes.md`.

## Where Zod belongs

Untrusted or boundary data: `JSON.parse`, env, cookies, headers, URL / search, FormData, request bodies, `localStorage` / `sessionStorage`, postMessage, third-party payloads.

**Not Zod:** React props, values already parsed by a parent schema, in-process arguments the compiler already types from trusted callers.

## Contract from known data

Schema the input as we know it (who writes it, the persisted shape, an API we own), not every case imaginable.

| Do                                                         | Do not                                               |
| ---------------------------------------------------------- | ---------------------------------------------------- |
| Schema the fields the producer actually writes             | `.optional()` / nullable / union "just in case"      |
| `z.object({ token: z.string() })` when that is the JSON    | `z.record(z.unknown())` then extra runtime narrowing |
| Reuse one schema; `z.infer<typeof Schema>` at the boundary | Duplicate TS interfaces _and_ a looser schema        |
| `safeParse` when you must return 4xx / fallback            | `parse` then catch-all that hides contract bugs      |
| Zod 4 APIs from current docs (`import { z } from 'zod'`)   | Zod 3-only APIs, `@tanstack/zod-adapter`             |

**Example:** `tokenFromAuthJson` (`src/utils/auth.ts`, if present). If our code writes `{ token: string }`, schema that. Accept `access_token`, a nested `data.session` or empty objects only if something in this repo still produces them.

## GeoJSON

Never hand-write GeoJSON. Each need has one owner:

| Need                            | Use                                                                          |
| ------------------------------- | ---------------------------------------------------------------------------- |
| Types                           | `@types/geojson` — `GeoJSON.Point`, `Feature`, `FeatureCollection`           |
| Constructing a feature          | Turf helpers — `point()`, `lineString()`, `featureCollection()`              |
| Parsing GeoJSON we did not make | A Zod schema, then `z.infer` (never `parse(x) as GeoJSON.FeatureCollection`) |

`@types/geojson` and per-function `@turf/*` imports are the FMC defaults (skill `tech-stack`).

Not:

```ts
const geometry = { type: 'Point' as const, coordinates: [lng, lat] }
const fc = { type: 'FeatureCollection', features } as GeoJSON.FeatureCollection
```

Yes; the helper returns a typed value, so `as const` and the cast disappear:

```ts
import { featureCollection, point } from '@turf/helpers'

const marker = point([lng, lat], { id })
const fc = featureCollection([marker])
```

For data crossing a boundary (API response, WASM string, uploaded file, `localStorage`), parse it and infer the type from the schema:

```ts
const parsed = FeatureCollectionSchema.parse(JSON.parse(raw))
```

Reuse the app's existing helper or schema (the third Search line finds them). Add no new GeoJSON validation library, and do not hand-roll `z.object({ type: z.literal('Point'), … })` next to an existing schema.

Type-only GeoJSON (React props, a value a parent already parsed) is a why-not: `@types/geojson` is enough.

## Why-not (record, do not convert)

- TypeScript-only (no runtime value)
- Already `validateSearch` / parent `safeParse` output
- Prisma / generated client types for rows we already loaded
- Narrowing after a schema (`.discriminatedUnion` already did it)

## Search (give to `Explore`)

Focus on untrusted values (`JSON.parse`, env, cookies, request bodies), not every `as` in the app.

```bash
rg -n -g '*.ts' -g '*.tsx' -e 'JSON\.parse' -e "from 'zod'" -e 'from "zod"' -e 'safeParse' -e 'tokenFromAuthJson' -e 'validateSearch'
rg -n -g '*.ts' -g '*.tsx' -e 'process\.env' -e 'as unknown' -e 'as any'
rg -n -g '*.ts' -g '*.tsx' -e "type: '(Point|LineString|Polygon|Feature|FeatureCollection)'" -e 'GeoJSON\.' -e "from '@turf"
```

The third line finds hand-built GeoJSON and shows which helpers the app already imports.

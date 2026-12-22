# Router search serialization (clean share URLs)

The default `stringifySearch` percent-encodes characters that are safe in query values, so share links read `answers=%7B%22sidepath%22%3A%22yes%22%7D`. FMC apps decode them again.

Reference app: `osm-traffic-sign-tools` → `routerSearch.ts`. Map viewport: [map-search-param.md](map-search-param.md). `<Map>` sync: skill `react-map-gl` → `map-url-state.md`. Upstream: [custom search param serialization](https://tanstack.com/router/latest/docs/framework/react/guide/search-params#custom-search-param-serialization).

## Required `router.tsx` setup

Every FMC app sets `parseSearch` / `stringifySearch` in `createRouter`, even before any param needs a special encoding.

```ts
import { createRouter } from '@tanstack/react-router'
import { routerSearch } from '@/shared/routing/routerSearch' // or feature-local path

export const getRouter = () => {
  const router = createRouter({
    routeTree,
    trailingSlash: 'never',
    parseSearch: routerSearch.parse,
    stringifySearch: routerSearch.stringify,
    // …context, defaultPreload, error/pending components, Query integration
  })
  return router
}
```

Root route, so URLs stay canonical with `trailingSlash: 'never'`:

```ts
beforeLoad: ({ location }) => {
  const { pathname, searchStr, hash } = location
  if (pathname.length <= 1 || !pathname.endsWith('/')) return
  const stripped = pathname.replace(/\/+$/, '') || '/'
  throw redirect({
    href: `${stripped}${searchStr}${hash ? `#${hash}` : ''}`,
    replace: true,
  })
},
```

## Layer 1: pretty JSON (all apps)

Parse stays the default. Stringify runs the default, then decodes the safe characters. `%2F` → `/` keeps `map=13.5/52.4918/13.4261` readable.

```ts
import { parseSearchWith, stringifySearchWith } from '@tanstack/react-router'

const parseSearch = parseSearchWith(JSON.parse)
const stringifySearchDefault = stringifySearchWith(JSON.stringify)

/** Decode safe query-value characters after default stringify. */
const makeSearchPretty = (searchString: string) =>
  searchString
    .replaceAll('%22', '"')
    .replaceAll('%2C', ',')
    .replaceAll('%27', "'")
    .replaceAll('%28', '(')
    .replaceAll('%29', ')')
    .replaceAll('%3A', ':')
    .replaceAll('%3B', ';')
    .replaceAll('%5B', '[')
    .replaceAll('%5D', ']')
    .replaceAll('%7B', '{')
    .replaceAll('%7D', '}')
    .replaceAll('%2F', '/')

export const routerSearch = {
  parse: parseSearch,
  stringify: (search: Record<string, unknown>) => makeSearchPretty(stringifySearchDefault(search)),
}
```

Keep these encoded, because they break URLs: `#`, `&`, `=`, `<`, `>`, `` ` ``, `%`, `+`.

`parseSearchWith(JSON.parse)` returns objects or arrays for JSON-shaped values and numbers for bare digits (`q=241` → `241`). Coerce in Zod (`z.coerce.string()`, preprocess). Zod owns validation, including these quirks and legacy shapes.

## Layer 2: per-param encoding

Each param uses the smallest encoding that round-trips and stays readable.

| Shape                   | Encoding                                                         | Example                                  |
| ----------------------- | ---------------------------------------------------------------- | ---------------------------------------- |
| Enum / flag             | plain string, omit at default                                    | `qa=actionable`                          |
| List of tokens          | comma-separated, `.split(',')`                                   | `focus=area1,area2`                      |
| Structured but bounded  | domain compact string (custom parse/serialize in Zod preprocess) | `answers=240.sidepath.yes,237.color.red` |
| Small object / array    | TanStack JSON + pretty stringify                                 | `filter={"users":[1,2]}`                 |
| Slash-containing scalar | custom string, no `encodeURIComponent`                           | `map=13.5/52.4918/13.4261`               |
| **Large** nested state  | **jsurl2** (optional)                                            | `notesMode=(folder~7~…)`                 |

Put per-param logic in the route's `validateSearch` schema (`.preprocess`, `.transform`, `parseX` / `serializeX`). Move it to `shared/<domain>/searchSchemas.ts` when other routes or server redirects use it. Compact formats also accept the JSON or object shapes of old URLs (osm-traffic-sign-tools `answersParam.ts`). Never `encodeURIComponent` custom serialize output.

## Layer 3: jsurl2 (large objects only)

Use [jsurl2](https://github.com/wmertens/jsurl2) only when a param holds a large nested object and both JSON and a compact format are unwieldy (FMC region modes: `notesMode`, `draw`, legacy `config`). For a route-owned jsurl param:

1. Add the key to `jsurlSearchKeys` (see `tilda-geo-modes` -> `jsurlRouterSearch.ts`).
2. Register the same key in `searchParamsRegistry` (redirect allowlist).
3. Reuse shared `jsurlParse` / `jurlStringify` everywhere (router helpers, server redirects, tests).

```ts
// Only for keys in jsurlSearchKeys: wrap the Layer 1 helpers
export const parseSearchWithJsurl = (searchStr: string) => {
  const search = routerSearch.parse(searchStr)
  for (const key of jsurlSearchKeys) {
    if (typeof search[key] === 'string') search[key] = jsurlParse(search[key])
  }
  return search
}
```

## Writing search params

- **History:** pass `replace: true` for toggles, filters and viewport updates. Push only for real navigation.
- **Clear on default:** set the key to `undefined`, or use [`stripSearchParams`](https://tanstack.com/router/latest/docs/framework/react/guide/search-params#transforming-search-with-search-middlewares). Zod defaults affect reading only.
- **Throttle** frequent writes (map pans) with `@tanstack/react-pacer` ([map-search-param.md](map-search-param.md)).

Use one route-local `updateSearch` wrapper. Setters then compose from a fresh `prev`, and `undefined` deletes a key:

```ts
import { getRouteApi, useNavigate } from '@tanstack/react-router'
import type { RegionSearch } from '@/shared/regionen/regionSearchSchemas'

const regionRouteApi = getRouteApi('/regionen/$regionSlug')

type NavigateOptions = {
  replace?: boolean
}

export const useRegionSearchNavigation = () => {
  const search = regionRouteApi.useSearch()
  const navigate = useNavigate({ from: '/regionen/$regionSlug' })

  const updateSearch = (
    partial: Partial<RegionSearch> | ((prev: RegionSearch) => Partial<RegionSearch>),
    options?: NavigateOptions,
  ) => {
    void navigate({
      search: (prev) => {
        const updates = typeof partial === 'function' ? partial(prev) : partial
        const next: Record<string, unknown> = { ...prev }

        for (const [key, value] of Object.entries(updates)) {
          if (value === undefined) {
            delete next[key]
          } else {
            next[key] = value
          }
        }

        return next as RegionSearch
      },
      replace: options?.replace,
    })
  }

  return { search, updateSearch, navigate }
}
```

## Reuse

Use the same parse and serialize helpers in routes, redirect builders, export links and tests. Register every preserved query key in `searchParamsRegistry` (or the app's equivalent), so redirects keep it.

## Tests

- Pretty stringify keeps `["foo","bar"]` and `{"a":1}` readable; round-trips through `parse` + `stringify`.
- Per-param compact formats round-trip and accept legacy JSON / object shapes.
- Map slashes readable; legacy `%2F` still parses.
- jsurl keys use `(` / `!` syntax; non-jsurl params unchanged.
- Broken input: router helpers parse tolerantly; Zod `.catch()` recovers. They do not throw.

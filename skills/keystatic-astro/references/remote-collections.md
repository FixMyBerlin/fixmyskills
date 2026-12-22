# Remote / fetched collections

Build-time API data loaded through Astro content collections.

**Loader contract (Astro 5+):** `defineCollection({ loader })` takes one of two things:

- a `Loader` object, which `glob()` and `file()` return;
- a function `() => Promise<entries>` that returns entries with a string `id` (an array, or an object keyed by id).

A function loader returns entries, never a `Loader` object. The return value of `glob()` or `file()` is not data: do not parse it or return it from a function loader.

## Decision flow

```
Need editors to pick/reference this data in Keystatic?
├── Yes → Pattern C (fetch-to-disk + readonly Keystatic)
└── No
    ├── Need local CMS override of same shape?
    │   └── Pattern D (local + remote merge)
    ├── API reliable enough for every build?
    │   ├── Yes → Pattern A (in-memory fetch)
    │   └── No  → Pattern B (fetch + committed fallback)
    └── Just a one-off script?
        └── Use scripts/ + committed JSON; wire loader to glob or file()
```

## Pattern A — In-memory fetch

**Files:** `cms/{name}Astro.ts`, `cms/{name}Schema.ts`

Throw on an empty result, so the build never ships without the data. CI must reach the API; there is no offline fallback.

```ts
export const astroRemoteItemsDefinition = defineCollection({
  loader: async () => {
    const apiUrl = `${apiBaseUrl}/items`
    const data = await (await fetch(apiUrl)).json()
    const parsed = z.array(RemoteItemSchema).parse(data)
    if (parsed.length === 0) {
      throw new Error(`ERROR: Fetching ${apiUrl} returned an empty array.`)
    }
    return parsed
  },
  schema: () => RemoteItemSchema,
})
```

## Pattern B — Fetch with JSON fallback

**Files:** `cms/{name}Astro.ts`, `cms/{name}Schema.ts`, `src/content/{name}/index.json`, optional `scripts/{name}/process.ts`

Fetch live first. On an error or an empty result, read the committed JSON. A script refreshes the fallback file; its README says why the fallback exists.

```ts
import { readFile } from 'node:fs/promises'

loader: async () => {
  // `file()` returns a Loader object, not data. Read the committed JSON with fs instead.
  async function fallback() {
    const json = JSON.parse(await readFile('src/content/{name}/index.json', 'utf-8'))
    return ApiSchema.parse(json).features
  }
  const raw = await fetch(apiUrl)
  if (!raw.ok) return fallback()
  const features = await enrich(ApiSchema.parse(await raw.json()).features)
  if (features.length === 0) return fallback()
  return features
}
```

Each returned feature needs a string `id`. If the fallback file is a plain array of entries with `id`, it can instead be the whole loader for offline builds: `loader: file('src/content/{name}/index.json')`.

## Pattern C — Fetch-to-disk + glob

**Files:** `{name}Astro.ts`, `{name}Keystatic.ts`, `{name}Schema.ts`

`fetchAndStore()` calls the API, writes `src/content/{name}/{id}.json`, deletes files of IDs the API no longer returns, and may write an aggregate cache to `src/content_cache/`. The collection then reads the files with the `glob()` helper like any local JSON collection.

The Keystatic collection is readonly, with `[READONLY]` labels. Editors see the data and reference it with `fields.relationship` from other collections; they do not edit it.

```ts
export const astroRemoteItemsDefinition = defineCollection({
  // Top-level await: `customLoader()` resolves to a Loader object (from glob()), which is what
  // `loader` accepts. Do NOT pass the function itself as `loader`: a function-form loader must
  // return entries, not a Loader.
  loader: await customLoader(),
  schema: () => RemoteItemSchema,
})

async function customLoader() {
  await fetchAndStore() // runs when the content config is evaluated
  return loader(basePath, 'json')
}
```

Because the fetch runs while `content.config.ts` is evaluated (including `astro sync` and dev start), keep it fail-fast.

## Pattern D — Local CMS + remote merge

Two Astro collections, one page contract:

| Collection    | Source  | Keystatic | Loader                              |
| ------------- | ------- | --------- | ----------------------------------- |
| `localItems`  | Editors | yes       | `glob` on `src/content/localItems/` |
| `remoteItems` | API     | none      | async fetch                         |

`local{Name}Schema.ts` imports the remote schema and omits or transforms fields that do not suit the CMS (comma-separated strings, fields only the API provides).

Merge in the page:

```ts
const localItems = await getCollection('localItems')
const remoteItems = await getCollection('remoteItems')
const allItems = [...localItems, ...remoteItems]
```

```ts
// getStaticPaths merges both; slug = item.data.id
export type Item = CollectionEntry<'localItems'> | CollectionEntry<'remoteItems'>
```

Only the local collection goes into `keystatic.config`.

## Notes

- Put the API base URL in a shared const (e.g. `config/api.ts`).
- Inline MDX fields of local entries may need a custom `Markdown` component instead of `render()`: [Keystatic #1318](https://github.com/Thinkmill/keystatic/discussions/1318).
- Runtime fetches in the browser are not content collections; keep them in components.

---
name: keystatic-astro
description: >-
  Keystatic + Astro Content Layer: CMS schemas, content collections, glob loaders, MDX blocks,
  fetched collections. Use when changing keystatic.config, content.config.ts or Keystatic
  collections.
user-invocable: true
---

# Keystatic + Astro

Keystatic writes Git-tracked files. Astro reads them through the Content Layer (`getCollection`, `getEntry`, `render`). Do not use Keystatic's `createReader`.

Match `@astrojs/*` and `@keystatic/*` APIs to the versions in the project's lockfile. Check the docs before guessing an API:

- Astro: use `search_astro_docs` from the [Astro Docs MCP server](https://mcp.docs.astro.build/) when it is enabled, else [docs.astro.build](https://docs.astro.build).
- Keystatic: [keystatic.com/docs](https://keystatic.com/docs/introduction). It has no `llms.txt`; fetch the pages.

## Files

```
astro.config.mjs                 # from examples/astro.config.example.mjs
keystatic.config.ts              # storage, ui.navigation, GitHub repo, brand; imports every keystatic*Config
src/content.config.ts            # export const collections = { ... } with every astro*Definition
cms/
├── {name}Keystatic.ts           # keystatic{Name}Config, basePath, shared enums
├── {name}Astro.ts               # astro{Name}Definition: defineCollection + loader + Zod schema
├── {name}Schema.ts              # Zod schema shared by an API response and the collection
├── local{Name}Schema.ts         # local CMS variant of a remote schema (omit/transform fields)
├── utils/loader.ts              # glob() helper used by every local collection
└── components/
    ├── mdxComponentsKeystatic.ts    # block registry for the CMS: mdxComponentsKeystatic('faqs')
    ├── mdxComponentsAstro.astro     # block registry for the site: <Content components={...} />
    ├── {Block}/
    │   ├── keystatic.{Block}.config.ts  # block() schema + ContentView preview
    │   ├── {Block}.astro                # site render
    │   └── KeystaticPreview.tsx         # optional CMS image preview
    └── keystaticComponents/         # custom Keystatic fields (map picker, color picker)
```

Use `.ts` for schema files. Use `.tsx` only for files with JSX.

## Environment

Copy [examples/astro.config.example.mjs](examples/astro.config.example.mjs) to `astro.config.mjs` and add the site's integrations. It loads `.env` with Vite's `loadEnv`, because Astro does not load `.env` into `astro.config.mjs`. Two flags switch the build:

- `ASTRO_ENABLE_KEYSTATIC`: adds `keystatic()`. Keep it `false` for static production builds.
- `ASTRO_USE_NETLIFY_ADAPTER`: adds the Netlify adapter for the CMS host. Its SSR functions need their own Bun install config: skill `tech-stack` → `references/bun-install.md#netlify-ssr-and-function-packaging`.

Use `output: 'static'`; the Keystatic routes render on demand through the adapter.

Each deploy target has an env example:

- [`.env.example.local`](examples/.env.example.local): local dev; Keystatic `local`, Keystatic on.
- [`.env.example.netlify`](examples/.env.example.netlify): CMS host; Keystatic `github`, adapter on.
- [`.env.example.ionos`](examples/.env.example.ionos): static production build; Keystatic off, values for CI only.

Declare `KEYSTATIC_STORAGE_KIND` as `access: 'public'`, `context: 'client'` in `env.schema`, so `keystatic.config.*` can import it from `astro:env/client`.

## Paired files per collection

Every Keystatic-managed collection has a `{name}Keystatic.ts` and a `{name}Astro.ts`. Export enums and paths from the Keystatic file and import them in the Astro file; never duplicate them. Import `z` from `astro/zod`.

```ts
// cms/faqsKeystatic.ts
export const categoryEnumAndOrder = ['Allgemein', 'Planung & Bau', ...] as const
export const basePath = 'src/content/faqs'
export const keystaticFaqsConfig = collection({ ... })

// cms/faqsAstro.ts
import { defineCollection } from 'astro:content'
import { z } from 'astro/zod'
import { basePath, categoryEnumAndOrder } from './faqsKeystatic'
import { loader } from './utils/loader'

export const astroFaqsDefinition = defineCollection({
  loader: loader(basePath, 'mdx'),
  schema: z.object({ category: z.enum(categoryEnumAndOrder), ... }),
})
```

```ts
// cms/utils/loader.ts
import { glob } from 'astro/loaders'

export const loader = (contentBase: string, format: 'mdx' | 'json' | 'yaml') => {
  const base = contentBase.startsWith('/') ? `.${contentBase}` : contentBase
  return glob({ base, pattern: `**\/[^_]*.${format}` }) // skips _-prefixed drafts and partials
}
```

For one JSON or YAML file with many entries, use Astro's `file()` loader instead.

To add a local collection:

1. Write `{name}Keystatic.ts` and `{name}Astro.ts` as above.
2. Register them in `keystatic.config.*` (collections or singletons, plus `ui.navigation`) and in `src/content.config.ts`.
3. Run `astro sync`.

## Content layout

The Keystatic `path` must match the folder on disk. The collection key is camelCase: `homepageFacts` → `src/content/homepageFacts/`.

| Type            | Keystatic                                        | Astro loader                                           | Files                       |
| --------------- | ------------------------------------------------ | ------------------------------------------------------ | --------------------------- |
| MDX collection  | `collection`, `format: { contentField: 'body' }` | `loader(basePath, 'mdx')`                              | `*.mdx`                     |
| YAML collection | `collection`, no `contentField`                  | `loader(basePath, 'yaml')`                             | `*.yaml`                    |
| JSON collection | `collection`, `format: { data: 'json' }`         | `loader(basePath, 'json')`                             | `*.json`                    |
| Singleton       | `singleton`, one folder                          | `loader(basePath, 'mdx')`, registered in `collections` | `index.mdx` or `index.yaml` |

A singleton can write several files into its folder. Read each part on its own with `getEntry(name, id)`:

```
src/content/homepage/
├── index.mdx                # frontmatter + bodyBeforeQuotes → getEntry('homepage', 'index')
├── bodyAfterQuotes.mdx
└── bodyAfterMilestones.mdx  # → getEntry('homepage', 'bodyaftermilestones')
```

`fields.relationship({ collection: 'other' })` stores the target's entry slug.

CMS list settings:

- `slugField` on slug-driven collections (`title`, `name`, `imageAlt`).
- `columns: ['title', 'position', 'externalId']` for the list view.
- `entryLayout: 'form'` on content-heavy singletons.
- `[READONLY]` in the labels of API-synced collections; only the fetch writes them.

## MDX and images

Turn off Keystatic's built-in MDX images on every MDX field: `fields.mdx({ options: { image: false } })`. Images in MDX are custom `block()` components. Pass the block registry on every render: `<Content components={mdxComponentsAstro} />`.

- **Next to content** (hero, logos): Keystatic `directory: 'src/content/{collection}'`. In Astro, `image()` in the Zod schema → `Picture` from `astro:assets`.
- **MDX block images**: `directory: 'src/assets/{context}/'`. In Astro, `getImage()` + `import.meta.glob` ([Keystatic recipe](https://keystatic.com/docs/recipes/astro-images#content-component-images)).
- **Public downloads**: `public/downloads/{path}/`. Direct URL, not fingerprinted.

## Remote collections

API data loaded at build time. Register it in `src/content.config.ts` only, not in `keystatic.config` (except pattern C).

| Pattern                           | In Keystatic | Use when                                        |
| --------------------------------- | ------------ | ----------------------------------------------- |
| **A. In-memory fetch**            | No           | Pure API data; CI can always reach the API      |
| **B. Fetch + committed fallback** | No           | The API is unreliable; offline builds must work |
| **C. Fetch-to-disk + glob**       | Readonly     | Editors reference the entries in Keystatic      |
| **D. Local + remote merge**       | Local only   | One page template for CMS and API entries       |

Code, decision flow and merge details: [references/remote-collections.md](references/remote-collections.md).

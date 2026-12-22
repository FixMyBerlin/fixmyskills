# TanStack Start — Server Components (RSC)

> Experimental. The RSC API may still change. FMC apps do not enable it by default.

Upstream: [Server Components](https://tanstack.com/start/latest/docs/framework/react/guide/server-components)

**Related:** [client-server-boundaries.md](client-server-boundaries.md) (where RSC code lives) · [selective-ssr.md](selective-ssr.md) (pairing with `ssr`)

---

## When to use RSC

The default FMC data flow is loaders + `createServerFn` + React Query ([execution-model.md](execution-model.md), skill `tanstack-router-conventions` → `references/router-and-query.md`). Use RSC only for:

- Heavy server-only rendering (markdown, syntax highlighting) without bloating the client bundle
- Server-rendered UI composed with client interactivity via **slots**
- Progressive streaming of server-rendered widgets

Route files hold no async server components. Create the UI in a `createServerFn` in `*.functions.ts`, return it from the route `loader`, and render it as `{Renderable}` or `<CompositeComponent src={...} />`.

---

## Setup

FMC Start apps use Vite, not Rsbuild (e.g. [tilda-geo `app/vite.config.ts`](https://github.com/FixMyBerlin/tilda-geo/blob/main/app/vite.config.ts)): `nitro`, `tailwindcss`, `tanstackStart`, `viteReact({ compiler: true })` with peer `oxc-transform-react`.

RSC adds to that setup. Follow the upstream [**Setup → Vite**](https://tanstack.com/start/latest/docs/framework/react/guide/server-components#setup) steps (`@vitejs/plugin-rsc`, enable `rsc` in `tanstackStart`, add `rsc()`). In FMC configs, keep plugin order: existing plugins → `tanstackStart({ rsc: { enabled: true } })` → `rsc()` → `viteReact({ compiler: true })`. Requirements: React 19+, Vite 7+.

---

## Upstream sections

Read these in [Server Components](https://tanstack.com/start/latest/docs/framework/react/guide/server-components):

- Helpers (`renderServerComponent`, `createCompositeComponent`): `#quick-start`
- Slot types (`children`, render props, component props): `#passing-props-and-composition`
- Router / Query caching, `structuralSharing: false`, invalidation: `#caching`
- `ssr: 'data-only'` / `ssr: false` with RSC: `#combining-with-selective-ssr`
- Parallel fetches, bundling, streaming, generators: `#advanced-patterns`
- Route vs widget errors: `#error-handling`
- `React.cache`, `Link`, CSS: `#tips`
- Slot opacity, serialization rules, experimental status: `#rules-and-limitations`, `#current-status`
- `renderToReadableStream`, `createFromFetch`: `#low-level-flight-stream-apis`

---

## FMC pairing notes

### Caching with Query

Use the FMC loader + Query pattern. RSC adds one constraint on top of upstream [Caching → TanStack Query](https://tanstack.com/start/latest/docs/framework/react/guide/server-components#tanstack-query): **`structuralSharing: false`** on any `*QueryOptions` that cache RSC values.

### Selective SSR

Pick route `ssr` for RSC loaders as in [selective-ssr.md](selective-ssr.md#server-components--selective-ssr). Upstream examples: [Combining with Selective SSR](https://tanstack.com/start/latest/docs/framework/react/guide/server-components#combining-with-selective-ssr).

### Error handling

Route-level loader failures → route `errorComponent` ([client-server-boundaries.md](client-server-boundaries.md#error-handling)). Widget-level isolation (deferred promise + `ErrorBoundary` + `Suspense`) → official [Error Handling → Component Level Errors](https://tanstack.com/start/latest/docs/framework/react/guide/server-components#component-level-errors).

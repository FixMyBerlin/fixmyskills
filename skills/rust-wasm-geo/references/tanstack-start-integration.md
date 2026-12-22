# Rust / WASM geo: TanStack Start integration

Start uses the same Vite WASM plugins as an SPA ([vite-spa-integration.md](vite-spa-integration.md)). WASM must never initialize during server render or in server-only modules. Pair with skill `tanstack-start-conventions`.

```typescript
// vite.config.ts
import { tanstackStart } from '@tanstack/react-start/plugin/vite'
import { defineConfig } from 'vite'
import topLevelAwait from 'vite-plugin-top-level-await'
import wasm from 'vite-plugin-wasm'

export default defineConfig({
  plugins: [tanstackStart(), wasm(), topLevelAwait()],
  optimizeDeps: { exclude: ['geo-isochrone'] },
})
```

## Where WASM may be imported

- Route components rendered on the client, `wasm.ts`, feature hooks: yes, with lazy init.
- `*.server.ts`, `*.functions.ts` / `createServerFn`: no. For server compute use native Rust or precomputed assets.
- Route `loader` / `beforeLoad` and any shared `utils/` they import: no `wasm.ts` anywhere in that module graph.

Keep the WASM graph a leaf: feature folder → `wasm.ts` → `wasm/<crate>/pkg/`.

## SSR and route `ssr`

The `--target web` glue loads the `.wasm` via `fetch`, which does not work in the SSR server bundle. So WASM runs in the browser only.

- Map-heavy page with server auth and Query preload: `ssr: 'data-only'`.
- Fully client-first tool: `ssr: false`.
- Both init WASM lazily after hydration, from a mutation or handler.

Details: skill `tanstack-start-conventions` → `references/selective-ssr.md`.

A static import of `wasm.ts` is fine. WASM loads on the first `ensureWasm()` call. Never call it at module load or from a `loader` / `beforeLoad`.

```typescript
// IsochroneTool.tsx: client component under a data-only map route
export function IsochroneTool() {
  const buffer = useBufferPolygon() // useMutation({ mutationFn: bufferPolygon })
  return <button onClick={() => buffer.mutate({ ... })}>Buffer</button>
}
```

- Loaders and Query fetch the GeoJSON or bincode assets.
- A client mutation runs the Rust compute once the data is there.

## Folder layout

```
app/
├── src/
│   ├── routes/regions/$regionSlug/map.tsx   # thin route, ssr: 'data-only'
│   └── features/isochrone/
│       ├── wasm.ts
│       ├── useIsochrone.ts
│       └── IsochronePanel.tsx
└── wasm/geo-isochrone/                      # Rust crate, wasm-pack output in pkg/
```

## Server-side Rust

Compute that must run on the server (batch jobs, API responses) uses a native Rust binary or service, not the `wasm-pack` browser target. Expose the results as GeoJSON or bincode via `createServerFn` or an API route.

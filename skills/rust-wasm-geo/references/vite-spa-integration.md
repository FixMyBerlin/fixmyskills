# Rust / WASM geo: Vite SPA integration

Plain Vite + React SPA without TanStack Start. Stack: skill `tech-stack`.

## Vite config

```typescript
import wasm from 'vite-plugin-wasm'
import topLevelAwait from 'vite-plugin-top-level-await' // WASM glue often needs top-level await
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react(), wasm(), topLevelAwait()],
  optimizeDeps: {
    exclude: ['geo-isochrone'], // the wasm-pack pkg name of each crate
  },
})
```

## Build the Rust crate

`wasm-pack` writes the JS glue and `.wasm` to the crate's `pkg/` by default.

```json
{
  "scripts": {
    "wasm:build": "cd wasm/geo-isochrone && wasm-pack build --target web",
    "dev": "bun run wasm:build && vite",
    "build": "bun run wasm:build && vite build"
  }
}
```

Each repo either commits `pkg/` or regenerates it in CI before `vite build`. Pick one and document it in the repo.

## Loading

Init WASM lazily, when the feature mounts or the user starts a heavy action. A top-level `await init()` in a module the entry imports blocks first paint.

```typescript
// useIsochrone.ts
import { useMutation } from '@tanstack/react-query'
import { bufferPolygon } from './wasm' // calls ensureWasm() inside

export function useBufferPolygon() {
  return useMutation({
    mutationFn: ({ fc, meters }: { fc: GeoJSON.FeatureCollection; meters: number }) => bufferPolygon(fc, meters),
  })
}
```

Main-thread WASM is the default. Move to a Worker only when profiling shows it still blocks. The Worker exposes the same `wasm.ts` API and passes the same GeoJSON strings or bincode bytes as messages.

## Troubleshooting

- `Failed to fetch dynamically imported module`: re-run `wasm-pack build` and check `optimizeDeps.exclude`.
- `WebAssembly.instantiate` error: build with `--target web`; check the plugins run before the build.
- Stale `pkg/` after a Rust change: rebuild the crate; Vite HMR only sees JS changes.

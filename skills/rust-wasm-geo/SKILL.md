---
name: rust-wasm-geo
description: >-
  Rust/WASM geo in FMC React apps: when to leave Turf, crate choice, wasm-bindgen, Vite integration.
  Use for slow Turf, OSM parsing, routing, isochrones, spatial indexes or wasm-pack.
user-invocable: true
---

# Rust / WASM geo

Stack defaults: skill `tech-stack`. This skill covers Rust/WASM geo only.

## Turf or Rust/WASM

Stay on Turf for single-feature ops on small GeoJSON, interactive editing feedback and prototypes.

Move to Rust/WASM when one of these holds:

- Profiling shows main-thread blocking over ~100 ms on target hardware.
- The work is OSM parsing, building a map model, isochrones, spatial indexes or graph routing.
- It runs repeated ops or polygon booleans on thousands of features.

For batch geometry on large arrays (not routing or OSM), use [geoarrow-wasm](https://github.com/geoarrow/geoarrow-js) instead of a custom crate.

## Crates

- Geometry / GeoJSON: `geo`, `geojson`
- Spatial index: `rstar`
- Road routing: `fast_paths`
- Graph algorithms: `petgraph`
- OSM → graph: [osm-reader](https://github.com/a-b-street/osm-reader) (a-b-street fork)
- Snap traces to roads: `route-snapper-graph`
- Polygon booleans: `i_overlay` (see [a-b-street/utils](https://github.com/a-b-street/utils))
- Contours / isolines: `contour`
- Serialized map models: `bincode` + `serde`
- Vector file I/O: `flatgeobuf`, `geozero`

Usage notes, the `Cargo.toml` template and the `wasm.ts` pattern: [crates-and-packages.md](references/crates-and-packages.md).

WASM support crates: `wasm-bindgen`, `serde-wasm-bindgen`, `wasm-bindgen-futures`, `console_error_panic_hook`, `getrandom` (wasm/js backend), `web-time`. Build with `wasm-pack build --target web` and `vite-plugin-wasm`.

Reference setups: [a-b-street/ltn](https://github.com/a-b-street/ltn), [a-b-street/15m](https://github.com/a-b-street/15m), [a-b-street/utils](https://github.com/a-b-street/utils).

## Project structure

One crate per app, named for what it computes (`geo-isochrone`, `route-buffer`, …).

```
app/
├── wasm/
│   └── geo-isochrone/          # Rust crate (wasm-pack output → pkg/)
│       ├── Cargo.toml
│       ├── pkg/                # wasm-pack output (generated, not hand-edited)
│       └── src/
│           ├── lib.rs          # #[wasm_bindgen] surface only
│           └── isochrone.rs    # pure geo logic
└── src/
    └── features/isochrone/
        ├── wasm.ts             # sole JS import of pkg — React never imports pkg directly
        └── useIsochrone.ts     # React hook / Query wrapper
```

- `lib.rs` holds only the `#[wasm_bindgen]` exports. Inner modules hold pure geo logic, testable without WASM.
- Keep durable compute state in Rust. Keep UI state in React (Zustand, URL or `useState`).

## Rules

- **Imports**: Only `wasm.ts` imports `pkg/`. Components and hooks import `wasm.ts`, never `pkg/` or a raw `.wasm`.
- **Boundary types**: Pass GeoJSON as a `string` or a bincode `Uint8Array`, not hand-built JS objects. Validate with Zod in `wasm.ts` after parsing.
- **Coordinates**: WGS84, `[lng, lat]` at every API boundary.
- **Init**: Call `ensureWasm()` from handlers or mutations, never at module load.
- **Server**: Never init WASM in `*.server.ts`, server loaders or `createServerFn` handlers. WASM runs on the client only, lazily after hydration.

## App integration

- Vite SPA without Start: [vite-spa-integration.md](references/vite-spa-integration.md)
- TanStack Start: [tanstack-start-integration.md](references/tanstack-start-integration.md)

## Related skills

- Map components, layers, events: `react-map-gl`
- Loaders, search params, Query: `tanstack-router-conventions`
- Route SSR, Start layout, server: `tanstack-start-conventions`
- Client UI state around map tools: `zustand-state-management`
- useEffect and map listeners: `react-dev`

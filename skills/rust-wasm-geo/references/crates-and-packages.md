# Rust / WASM geo: crates and packages

How each crate fits the JS boundary. Turf stays for small GeoJSON; import per function (`@turf/buffer`), not `import * as turf`.

## Crates

- **`geo`, `geojson`**: Return results as a GeoJSON string (`serde_json` + `geojson`) or as bincode bytes for large payloads. Do not build `JsValue` object graphs by hand: stringify once in Rust, `JSON.parse` once in `wasm.ts`.
- **`rstar`**: Build the index once in Rust. If queries repeat, keep it in a `#[wasm_bindgen]` struct.
- **`fast_paths`**: Shortest paths on a pre-built road graph. Build the graph with `petgraph`, `osm-reader` or `route-snapper-graph` offline or at init.
- **`petgraph`**: Custom graph logic where `fast_paths` assumptions do not fit.
- **`osm-reader`** ([a-b-street fork](https://github.com/a-b-street/osm-reader)): Parse OSM extracts into graph data. Ship the preprocessed graph to the browser as a bincode `Uint8Array`, never raw OSM.
- **`route-snapper-graph`**: Load the graph from a bincode model, not from JS objects.
- **`i_overlay`**: Polygon booleans at scale. Reference implementation: [a-b-street/utils](https://github.com/a-b-street/utils).
- **`contour`**: Cost or elevation surfaces to isolines and isochrone polygons.
- **`bincode` + `serde`**: Durable map and routing models across the boundary without JSON parsing. JS passes `new Uint8Array(buffer)`; Rust returns `Vec<u8>`.
- **`flatgeobuf`, `geozero`**: Vector file I/O at build or init time, not in interaction loops.

```rust
// lib.rs: thin surface
#[wasm_bindgen]
pub fn buffer_polygon(geojson: &str, distance_m: f64) -> Result<String, JsValue> {
    let geom: geojson::GeoJson = geojson.parse().map_err(|e| JsValue::from_str(&e.to_string()))?;
    // ... geo crate logic ...
    Ok(result_geojson_string)
}
```

## WASM dependency template (`Cargo.toml`)

```toml
[lib]
crate-type = ["cdylib"]

[dependencies]
# add with `cargo add <crate>` to get the latest
# wasm-bindgen
# serde (cargo add serde --features derive)
# serde-wasm-bindgen
# geo
# geojson
# domain crates: rstar, fast_paths, petgraph, …
# getrandom: WASM in the browser needs getrandom's wasm/js backend; check the getrandom docs for the version you get (0.2 used the `js` feature, 0.3+ uses a cfg flag)
```

Dev/build: `wasm-pack`, `console_error_panic_hook`, `web-time` as needed.

## `wasm.ts` boundary pattern

```typescript
import init, { buffer_polygon } from '../../../wasm/geo-isochrone/pkg/geo_isochrone'
import { z } from 'zod'

let ready: Promise<unknown> | null = null // shared by concurrent callers

export function ensureWasm() {
  ready ??= init().catch((error) => {
    ready = null // next call retries
    throw error
  })
  return ready
}

const geoJsonSchema = z.object({ type: z.literal('FeatureCollection'), features: z.array(z.unknown()) })

export async function bufferPolygon(geojson: GeoJSON.FeatureCollection, distanceM: number) {
  await ensureWasm()
  const out = buffer_polygon(JSON.stringify(geojson), distanceM)
  return geoJsonSchema.parse(JSON.parse(out)) as GeoJSON.FeatureCollection
}
```

Validate every string from Rust with Zod before it reaches React state or the map.

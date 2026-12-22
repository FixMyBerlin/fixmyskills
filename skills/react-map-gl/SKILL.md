---
name: react-map-gl
description: >-
  react-map-gl/maplibre patterns for FMC maps: declarative Source/Layer, useMap,
  interactiveLayerIds, event handlers, feature state, URL map state. Use when building or reviewing
  Map components, layers or click and hover handling.
user-invocable: true
---

# react-map-gl (MapLibre)

Import from `react-map-gl/maplibre`, not `react-map-gl`. Always import the CSS:

```tsx
import 'maplibre-gl/dist/maplibre-gl.css'
import { MapProvider, Map, Source, Layer, useMap } from 'react-map-gl/maplibre'
```

## Rules

- **Sources / layers**: Declare `<Source>` + `<Layer>` in JSX. Never call `addSource`, `addLayer`, `removeSource`, `removeLayer` or `setLayoutProperty` for app data.
- **Layer structure**: Flat siblings: one `<Source>` per source id, then its `<Layer>`s next to it, not nested.
- **Show / hide**: Toggle `layout.visibility` or stop rendering the layer.
- **Map events**: Put camera, pointer, load and tile events on `<Map>` callback props, not `useEffect` + `map.on(…)`. Use `useEffect` only to push React state into the map after load, or for events without a Map prop (`styleimagemissing`).
- **Map access**: Wrap the map and its sibling UI in `<MapProvider>`. Read the map with `useMap()`, keyed by `<Map id="…">`. Never pass a `ref` to `<Map>`.
- **Map ready**: Guard `getStyle`, `queryRenderedFeatures` and `setFeatureState` with `useMapLoaded()`, set in `onLoad`.
- **Debug exposure**: In `onLoad`, call `exposeMainMapForDebugging(event.target)` (dev and Playwright only). Agents and tests read `window.__mainMap`.
- **Clicks**: List pickable layer ids in `interactiveLayerIds` and read `event.features`. Use `queryRenderedFeatures` for picking only when restoring features from the URL.
- **Feature highlight**: React holds the inspector and form state. The map shows it via `setFeatureState` (paint) or a React `filter` layer. Clear old state before setting new. Features need ids (`promoteId` for vector).
- **Icons**: Fixed icons: `useMapImages`. Dynamic icons: `styleimagemissing` in a `useEffect` with `off()` cleanup and a `hasImage` guard.
- **Map props**: `attributionControl={false}` on `<Map>` with `<AttributionControl compact>` as a child. `RTLTextPlugin={false}` on every `<Map>`.
- **Viewport URL**: `?map=zoom/lat/lng` via the shared `parseMapParam` / `serializeMapParam`. Write on `onMoveEnd` with `history: 'replace'`. Never wrap the serialized value in `encodeURIComponent`.
- **View state**: Uncontrolled `initialViewState` seeded from the URL. Mirror the view state in React only when the app moves the camera itself.

## Which file to read

Read only the file for your task.

- Add or review `<Source>` / `<Layer>`, remove `addSource`: `declarative-source-layer.md`, `flat-source-layer.md`
- Show/hide layers: `layer-visibility-vs-unmount.md`
- Click/hover handler, choose a `<Map>` callback: `map-event-handlers.md`, `interactive-layer-ids.md`
- Cursor over features: `cursor-handling.md`
- Child/sibling needs the map instance: `map-provider-wrapper.md`
- `getStyle` / `queryRenderedFeatures` before load: `map-loaded-hook.md`
- Agent/E2E map inspection: `map-debug-exposure.md`
- Selected/hovered feature highlight, `setFeatureState`: `feature-state.md`
- Initial camera, fitBounds, bounds: `initial-view-state.md`
- `?map=` URL sync: `map-url-state.md`
- Attribution, locale, RTL text plugin: `map-props-attribution-locale.md`
- Missing or dynamic icons, `styleimagemissing`, `addImage`: `map-images.md`

All files are in `references/`. Related skills: `tanstack-router-conventions` (`?map=` contract), `zustand-state-management` (`useMapLoaded` store), `playwright-skill` (E2E map helpers).

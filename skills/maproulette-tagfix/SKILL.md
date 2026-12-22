---
name: maproulette-tagfix
description: >-
  Write or update a MapRoulette Tag Fix challenge: cooperativeWork GeoJSON, task_markdown, rebuilds.
user-invocable: true
disable-model-invocation: true
argument-hint: '[challenge name]'
---

# MapRoulette Tag Fix challenges

Example task line: [examples/tag-fix-task.ndjson](examples/tag-fix-task.ndjson). Docs: [Tag Fix](https://learn.maproulette.org/en-US/documentation/creating-cooperative-challenges/#creating-tag-fix-challenges), [external IDs](https://learn.maproulette.org/en-US/documentation/setting-external-task-identifiers/), [rebuild](https://learn.maproulette.org/en-US/documentation/rebuilding-challenge-tasks/), [line-by-line GeoJSON](https://learn.maproulette.org/en-US/documentation/line-by-line-geojson/).

## 1. Line-by-line GeoJSON

One task is one line with one `FeatureCollection`, prefixed with the RFC 7464 record separator. MapRoulette ignores `cooperativeWork` in a normal multi-feature GeoJSON and creates plain tasks instead.

```ts
const rs = String.fromCharCode(0x1e)
stream.write(`${rs}${JSON.stringify(taskFeatureCollection)}\n`)
```

## 2. One OSM ID string everywhere

Build ``osmId = `${type}/${id}` `` as a string (`way/123`, `node/456`, `relation/789`). Put the same value in:

- `features[0].properties.id`: the external task ID. Mustache `{{id}}` and the API lookup `GET /api/v2/challenge/{challengeId}/task/way%2F123` use it.
- `features[0].id`: rebuilds match on it.
- `cooperativeWork.operations[].data.id`: the element the Tag Fix changes.

MapRoulette matches rebuilds and editor preselection on this ID. A bare numeric ID or two different strings cause duplicate tasks or broken Tag Fixes. In instructions, use `{{id}}`, not `{{osmIdentifier}}`.

## 3. `cooperativeWork`

```json
"cooperativeWork": {
  "meta": { "version": 2, "type": 1 },
  "operations": [{
    "operationType": "modifyElement",
    "data": {
      "id": "way/123",
      "operations": [
        { "operation": "setTags", "data": { "cycleway:both": "no", "source": "official data" } },
        { "operation": "unsetTags", "data": ["old_tag"] }
      ]
    }
  }]
}
```

- `meta.type: 1` is Tag Fix: the mapper approves or rejects in MapRoulette, and MapRoulette writes to OSM. `type: 2` is an OSC change for JOSM.
- Encode only the pending tag changes, never tags already on OSM.
- One `setTags` can set several keys. Omit `unsetTags` when it would be empty.
- The geometry (`Point` or `LineString`) only places the map pin. MapRoulette sends only `cooperativeWork` as the edit.
- When the tags come from official or third-party data, drop tasks whose data licence does not allow the edit before export.

## 4. `task_markdown` and the challenge instruction

```ts
properties: {
  id: osmId,
  task_markdown: markdownBody.replaceAll('\n', ' \n'), // the space keeps line breaks in MapRoulette markdown
  task_updated_at: new Date().toISOString(),
}
```

Challenge `instruction`, set on create or update. Mustache fills it from the feature properties:

```text
## Kontext {{id}}

{{task_markdown}}

(Letzte Aktualisierung der Aufgabe: {{task_updated_at}})
```

`{{id}}` comes first, so mappers see the OSM reference at once. Per-task text goes into `task_markdown`; shared framing stays in the instruction.

## 5. Challenge source and rebuilds

On create or update, set `remoteGeoJson` to the data URL, or upload the line-by-line file. A static file (GitHub Pages, a `public/…` file regenerated in CI) works like a live API. Add `TagDiffWidget` to `taskWidgetLayout`, so mappers see the tag diff.

Create and update change only challenge metadata. Tasks change only on a rebuild, so rebuild after the source data changes:

```bash
# removeUnmatched=true drops incomplete tasks that are no longer in the feed
curl --fail -sS -X PUT \
  "https://maproulette.org/api/v2/challenge/${CHALLENGE_ID}/rebuild?removeUnmatched=true&skipSnapshot=true" \
  -H "apiKey: ${MAPROULETTE_API_KEY}" \
  -H "accept: */*"
```

In GitHub Actions, take the key from `${{ secrets.MAPROULETTE_API_KEY }}`. In the UI: Challenge → Rebuild. The feed can refresh more often than you rebuild; schedule rebuilds for when MapRoulette should pick up new tasks.

When one challenge mixes high- and low-value fixes, set `properties.priority` (e.g. `prio1`, `prio2`) and matching challenge priority rules.

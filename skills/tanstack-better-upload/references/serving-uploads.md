# Serving uploaded objects

Better Upload only uploads. Serving bytes to the browser needs a separate GET API route. Helper APIs: [s3-helpers.md](s3-helpers.md).

## Proxy or presigned URL

- **GET API route (`ssr: false`) with `getObject` or the shared `proxyS3Url`**: the default. Use it for private buckets, per-request auth, inline `<img src>`, `<video src>` and `<a download>`.
- **`presignGetObject`**: a time-limited direct S3 URL that skips your auth handler, e.g. for an email link or an export.

## FMC routes

- **Trassenscout**: `GET /api/:projectSlug/uploads/:id` (no filename) serves project uploads for `uploadUrl()` previews and downloads. `serveProjectUploadObject` checks auth.
- **tilda-geo-regions**: `GET /api/region-uploads/:id/:filename` serves region header logos. `$filename` is cosmetic. The logo is public when it is the active logo of a public region; otherwise admin-only.

Both stream from S3 with `proxyS3Url` or `getObject` + `Response`.

```ts
export const Route = createFileRoute('/api/$projectSlug/uploads/$uploadId/')({
  ssr: false, // handler-only API route: no validateSearch, see skill tanstack-start-conventions
  server: {
    handlers: {
      GET: async ({ request, params }) => {
        endpointAuth.inherited('auth enforced in serveProjectUploadObject')
        return serveProjectUploadObject(request.headers, {
          projectSlug: params.projectSlug,
          uploadId: params.uploadId,
        })
      },
    },
  },
})
```

## Dev only: `<img src="/api/...">` returns 404

Symptom: in Vite dev, an `<img src="/api/...">` preview returns 404. The POST upload works, production works, and `fetch('/api/...')` may work too.

Cause: Vite dev routes requests by `Sec-Fetch-Dest`. It sends `image`, `script`, `style`, `font`, `audio` and `video` requests to its static-asset pipeline, not to the TanStack Start handlers, and finds no file on disk. Production (Nitro) has no such middleware.

Fix: copy this plugin into each app that serves previews from `/api/` (tilda-geo-regions and trassenscout have it). Keep the copies the same.

```ts
// vite/forwardApiRequestsPastViteAssetMiddleware.ts
import type { Plugin } from 'vite'

/** Dev only: strip Sec-Fetch-Dest on /api/ so Vite passes `<img src="/api/...">` to the route handlers. */
export function forwardApiRequestsPastViteAssetMiddleware(): Plugin {
  return {
    name: 'forward-api-requests-past-vite-asset-middleware',
    enforce: 'pre', // required: must run before Vite's asset middleware
    configureServer(server) {
      server.middlewares.use((req, _res, next) => {
        if (req.url?.startsWith('/api/') && req.headers['sec-fetch-dest']) {
          delete req.headers['sec-fetch-dest']
        }
        next()
      })
    },
  }
}
```

```ts
// vite.config.ts
export default defineConfig({
  plugins: [
    forwardApiRequestsPastViteAssetMiddleware(), // early, before tanstackStart, nitro, etc.
    // ...
  ],
})
```

Skip the plugin when uploads are served only through presigned S3 URLs or blob URLs.

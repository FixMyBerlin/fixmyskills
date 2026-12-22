# First-time setup

One-time wiring before the first upload UI.

## Checklist

```
Better Upload:
- [ ] Install @better-upload/server and @better-upload/client at the same version
- [ ] Env vars and shared upload constants (bucket, region, limits)
- [ ] S3 bucket CORS for browser PUT
- [ ] createUploadRouter() in *.server.ts
- [ ] API route: POST → handleRequest, ssr: false
- [ ] Auth and validation in the handler or onBeforeUpload
- [ ] Client useUploadFiles({ route, api }) matches the server names and path
- [ ] Smoke test

Serving (when previews or downloads use GET /api/ routes):
- [ ] GET serve route (ssr: false) with auth in the handler
- [ ] forwardApiRequestsPastViteAssetMiddleware in vite.config.ts for <img src="/api/...">

react-dropzone (multi-file drag-and-drop only):
- [ ] Install and wire per dropzone-ui.md
```

## Packages

```bash
bun add @better-upload/server @better-upload/client # pin both to the same version
```

## Environment and constants

```env
S3_UPLOAD_KEY=
S3_UPLOAD_SECRET=
S3_UPLOAD_ROOTFOLDER=production   # prefix segment in object keys
```

```ts
// shared/uploads/config.ts
export const S3_BUCKET = 'my-bucket'
export const S3_REGION = 'eu-central-1'
export const S3_MAX_FILE_SIZE_BYTES = 1024 * 1024 * 50
export const S3_MAX_FILES = 10 // server route() reads maxFileSize and maxFiles from these
```

## S3 bucket CORS

```json
[
  {
    "AllowedOrigins": ["http://localhost:3000", "https://<prod-origin>"],
    "AllowedMethods": ["GET", "PUT", "POST", "DELETE"],
    "AllowedHeaders": ["*"],
    "ExposeHeaders": ["ETag"]
  }
]
```

Use the app's real dev and production origins.

## S3 client

Use one `getConfiguredS3Client()` (`aws()`) for the upload router and all helpers ([s3-helpers.md](s3-helpers.md)).

## API route

Keep the route thin and check auth in the handler module:

```ts
// routes/api/$projectSlug/upload/index.ts
import { createFileRoute } from '@tanstack/react-router'
import { handleProjectUploadRoute } from '@/server/uploads/upload-route-handlers.server'
import { endpointAuth } from '@/server/auth/endpointAuth.server'

export const Route = createFileRoute('/api/$projectSlug/upload/')({
  ssr: false, // API routes: ssr: false, no validateSearch, no `import '@tanstack/react-start/server-only'` marker in API route files
  server: {
    handlers: {
      POST: ({ request, params }) => {
        endpointAuth.inherited('auth enforced in handleProjectUploadRoute')
        return handleProjectUploadRoute(request, params.projectSlug)
      },
    },
  },
})
```

```ts
// server/uploads/upload-route-handlers.server.ts
import { handleRequest } from '@better-upload/server'
import { createUploadRouter } from './_utils/createUploadRouter'
import { endpointAuth } from '@/server/auth/endpointAuth.server'

export async function handleProjectUploadRoute(request: Request, projectSlug: string) {
  const session = await endpointAuth.projectMember({
    headers: request.headers,
    projectSlug,
    roles: editorRoles,
  })

  try {
    const router = createUploadRouter({
      keyPrefix: projectSlug,
      userId: Number(session.userId),
      onBeforeUpload: async (files) => {
        assertSupportedUploadMimeTypes(files)
      },
    })
    return await handleRequest(request, router)
  } catch (error) {
    return uploadErrorResponse(error)
  }
}
```

Router factory: [server-router.md](server-router.md). After the upload, persist with `createServerFn` in `*.functions.ts` from `onUploadComplete` and invalidate the upload list queries ([client-hooks.md](client-hooks.md)).

## Serving

Better Upload only uploads. Serving bytes back needs separate GET API routes ([serving-uploads.md](serving-uploads.md)).

## Smoke test

Sign in, upload a small file, then check the DB row and the S3 key. The network tab shows a POST to the upload API, then a PUT to S3.

---
name: tanstack-better-upload
description: >-
  Direct-to-S3 uploads in TanStack Start with Better Upload: presigned PUT, upload API routes,
  useUploadFiles, progress, DB persistence, react-dropzone for multi-file UX. Use for any upload
  feature.
user-invocable: true
---

# Better Upload (TanStack Start)

`@better-upload/server` and `@better-upload/client` upload files from the browser straight to S3 with presigned URLs. A TanStack Start POST handler signs the upload; the client uses `useUploadFiles` or `useUploadFile`.

Add `react-dropzone` only for multi-file drag-and-drop with batch progress. Single-file pickers, plain `<input>` and paste areas call `upload()` directly ([dropzone-ui.md](references/dropzone-ui.md)).

Upstream docs: [llms-full.txt](https://better-upload.com/llms-full.txt) · [quickstart](https://better-upload.com/docs/quickstart-single.mdx)

## Flow

```text
Client                          Server API route                 S3
──────                          ────────────────                 ──
file picker / dropzone onDrop
  → useUploadFiles.upload()  →  handleRequest(router)       →  PUT presigned
                                onBeforeUpload (auth, keys)
  → onUploadComplete
  → create*Fn (server fn)    →  separate RPC, not Better Upload
  → invalidate queries
```

An upload has two phases: the bytes go to S3, then a server function writes the DB row ([troubleshooting.md](references/troubleshooting.md)).

## Rules

- **Route name**: client `route: 'upload'` matches the key in `routes: { upload: route({...}) }`.
- **API path**: the client defaults to `/api/upload`. Set `api` when the TanStack route differs.
- **Handler**: `return handleRequest(request, router)`. Inside try/catch, use `return await`. There is no Next.js adapter.
- **Auth**: check auth in the handler or in `onBeforeUpload`. Mark the route with `endpointAuth.inherited(...)` when the handler checks auth.
- **DB after upload**: call `useMutation({ mutationFn: createUploadFn })` in `onUploadComplete`. `createUploadFn` is an app server function (trassenscout: `src/server/uploads/uploads.functions.ts`).
- **Boundaries**: write post-upload persistence as `createServerFn` in `*.functions.ts`. Import `@better-upload/server` only in server files.
- **S3 access**: use `getConfiguredS3Client()` (`aws()`) with `@better-upload/server/helpers`. Use `@aws-sdk/client-s3` only for an operation the helpers lack ([s3-helpers.md](references/s3-helpers.md)).
- **Serve via API**: `<img>` / `<video>` previews from GET `/api/` routes need `forwardApiRequestsPastViteAssetMiddleware()` in `vite.config.ts` in dev ([serving-uploads.md](references/serving-uploads.md)).

## References

- [first-time-setup.md](references/first-time-setup.md): packages, env, CORS, API route, smoke test. Start here for a new app.
- [server-router.md](references/server-router.md): server `Router`, `route()`, `onBeforeUpload`, metadata.
- [client-hooks.md](references/client-hooks.md): `useUploadFiles`, events, DB payload after complete.
- [dropzone-ui.md](references/dropzone-ui.md): multi-file dropzone UI with react-dropzone.
- [s3-helpers.md](references/s3-helpers.md): S3 client, `getObject`, `deleteObject`, `presignGetObject`.
- [serving-uploads.md](references/serving-uploads.md): GET proxy routes, `<img>` previews, dev Vite plugin.
- [troubleshooting.md](references/troubleshooting.md): errors, anti-patterns, debugging.

Related skills: `tanstack-start-conventions` (file boundaries, API routes, SSR) and `tanstack-router-conventions` (search params).

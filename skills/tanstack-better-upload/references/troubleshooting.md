# Troubleshooting

## Two phases

1. Bytes to S3: `useUploadFiles` → presigned PUT.
2. App record: `createServerFn` in `onUploadComplete`. Write it only after S3 completes. When the app tracks uploads in Postgres, always write it.

## Anti-patterns

- `uploadFiles()` with TanStack Query when you need progress UI. Use `useUploadFiles`.
- S3 keys or auth decided only on the client.
- Swallowing errors from `createUploadRecord`. This leaves orphan S3 objects.
- Importing `*.server.ts` into route files for anything but handlers (skill `tanstack-start-conventions`).
- `putObject` for browser uploads. Use the router and presigned URLs; `putObject` is for small server-side puts.
- `fetch` to S3 from a dropzone. Call `upload()`.

## Error handling

- **`onError`**: failures before S3 (network, too many files, auth). Show a banner.
- **`onUploadFail`**: some files failed at S3. Optional global handler.
- **`progress.error`**: one file's failure, shown in the progress list.
- **`RejectUpload` in `onBeforeUpload`**: server rejection with a message for the client. Why not a plain `Error`: [server-router.md](server-router.md).

## Symptoms

- **404 on POST**: client `api` differs from the TanStack route path.
- **Unknown route**: client `route` differs from the key in `routes: { upload: ... }`.
- **CORS error on PUT**: fix the S3 bucket CORS, not the app CORS.
- **401/403**: check that the handler's auth runs before `handleRequest`, and that the POST is same-origin so cookies are sent.
- **Dev 404 on `<img src="/api/...">`, production works**: add `forwardApiRequestsPastViteAssetMiddleware` ([serving-uploads.md](serving-uploads.md)).
- **0-byte file fails**: the route has `multipart: true`.

Client `accept` is a hint that mirrors the server `fileTypes`. Keep both in sync; the server validates.

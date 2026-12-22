# Better Upload: client hooks

Any file input can call these hooks: `<input onChange>`, a button with a picker, a paste handler, or a dropzone ([dropzone-ui.md](dropzone-ui.md)).

## useUploadFiles

```tsx
import { useUploadFiles } from '@better-upload/client'
import type { FileUploadInfo } from '@better-upload/client'

const { upload, control, isPending, progresses } = useUploadFiles({
  route: 'upload', // key in router.routes
  api: `/api/${projectSlug}/upload`, // omit for the default /api/upload
  onError: (error) => {
    const msg = error instanceof Error ? error.message : String(error)
    setUploadError(translateServerError(msg))
  },
  onUploadComplete: async ({ files }: { files: FileUploadInfo<'complete'>[] }) => {
    // Phase 2: one DB row per completed file
    for (const file of files) {
      await createUploadRecord(file) // app helper around createUploadFn (trassenscout: src/components/uploads/useUploadRecordCreation.ts)
    }
  },
})
// control = { upload, isPending, progresses }; pass it to dropzone components
```

For a single file, use `useUploadFile`; its control type is `UploadHookControl<false>`.

## DB payload

```ts
// file: FileUploadInfo<'complete'>
await createUploadFn({
  data: {
    title: file.name,
    externalUrl: getS3Url(file.objectInfo.key), // app URL helper, see below
    mimeType: file.type || null,
    fileSize: file.size || null,
    projectSlug,
    // relations...
  },
})
```

URL helpers: trassenscout `getS3Url(key)` in `src/shared/uploads/url.ts`; tilda-geo `s3VirtualHostedUrl({ bucket, key })` in `app/src/server/s3VirtualHostedUrl.server.ts`.

## Events

| Callback                  | When                                                |
| ------------------------- | --------------------------------------------------- |
| `onBeforeUpload` (client) | Before the request; transform or rename files       |
| `onUploadBegin`           | After the server returns presigned URLs, before PUT |
| `onUploadProgress`        | Per-file progress                                   |
| `onUploadComplete`        | At least one file succeeded                         |
| `onUploadFail`            | At least one file failed                            |
| `onError`                 | Critical failure; no file was uploaded              |
| `onUploadSettle`          | Always, after the batch finishes                    |

## Metadata

```ts
upload(files, { metadata: { surveyResponseId, surveySessionId } })
```

The server reads it as `clientMetadata` in `onBeforeUpload`. It is untrusted; validate it there with Zod ([server-router.md](server-router.md)).

## TanStack Query

Use `useUploadFiles` for the bytes and `useMutation` for the DB row. Call the low-level `uploadFiles()` / `uploadFile()` inside `useMutation` only when there is no progress UI.

`formatBytes(file.size)` from `@better-upload/client/helpers` formats sizes ("1.5 MB").

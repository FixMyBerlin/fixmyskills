# Better Upload: server router

## Router factory

Use a shared `createUploadRouter({ keyPrefix, userId, onBeforeUpload })` when several endpoints share the S3 config and differ in key prefix or validation.

```ts
import { route, type Router } from '@better-upload/server'

export function createUploadRouter(options: CreateUploadRouterOptions) {
  return {
    client: getConfiguredS3Client(), // aws(), see s3-helpers.md
    bucketName: S3_BUCKET,
    routes: {
      upload: route({
        multipleFiles: true,
        maxFileSize: S3_MAX_FILE_SIZE_BYTES,
        maxFiles: S3_MAX_FILES,
        onBeforeUpload: async ({ req, files, clientMetadata }) => {
          // auth, validation, key generation
          return {
            generateObjectInfo: ({ file }) => ({
              key: `${rootFolder}/${keyPrefix}/${crypto.randomUUID()}/${sanitize(file.name)}`,
              metadata: { userId: String(userId), source: 'uploadDropzone' },
            }),
            // bucketName: override per request
          }
        },
      }),
    },
  } satisfies Router
}
```

Keys combine the tenant scope (`projectSlug`, user id), a UUID and the filename cleaned with `sanitizeKey`. The `source` metadata helps debugging.

## Route options

```ts
route({
  multipleFiles: true,
  maxFiles: 10, // enforced on the server
  maxFileSize: 50 * 1024 * 1024, // bytes per file
  fileTypes: ['image/*', 'application/pdf'], // MIME allowlist
  multipart: true, // required above 5 GB, optional below; 0-byte files then fail
  partSize: 50 * 1024 * 1024, // multipart chunk size, default 50 MB
})
```

Set `fileTypes` on the route. Also validate in `onBeforeUpload` when the rules are complex, such as a list of Office MIME types.

## onBeforeUpload and RejectUpload

`onBeforeUpload` runs before the presigned URLs exist. It receives `req`, `files` and `clientMetadata`. Reject with `RejectUpload`:

```ts
import { RejectUpload } from '@better-upload/server'

if (!user) throw new RejectUpload('Not logged in')
```

Reason: `handleRequest` catches `RejectUpload` and returns HTTP 400 with `{ error: { type: 'rejected', message } }`. The client parses exactly this body, and `onError` reads `error.message`. `handleRequest` rethrows a plain `Error`; uncaught, it becomes a 500 without a readable message.

In trassenscout, `uploadErrorResponse` is only a catch-all for unexpected and auth errors. A wrapper like it must return the same `{ error: { message } }` shape. The client cannot parse a bare `{ error: 'string' }` and shows a generic message.

`onAfterSignedUrl` runs after the URLs exist; its `files` include `objectInfo`. Use it for logging and side effects that must not block the client.

## Client metadata

Validate client metadata with Zod in `onBeforeUpload`:

```ts
// client: upload(files, { metadata: { surveyResponseId: 1, surveySessionId: 2 } })
const params = SurveyUploadParamsSchema.safeParse({
  surveyResponseId: clientMetadata?.surveyResponseId,
  surveySessionId: clientMetadata?.surveySessionId,
})
if (!params.success) throw new RejectUpload('Missing or invalid survey session')
```

## handleRequest

`handleRequest` handles every protocol step (sign, complete multipart, …). Write no presign logic yourself.

```ts
return await handleRequest(request, router) // await inside try/catch so errors reach the catch
```

## Example: several upload endpoints

- **`/api/$projectSlug/upload`**: project member; `userId` in S3 object metadata.
- **`/api/survey-upload`**: public, bound to the survey session in `onBeforeUpload`; `surveyResponseId` and `surveySessionId` via client metadata.
- **`/api/support/documents/upload`**: admin; `keyPrefix: "support"`.

The client sets the matching `api` and passes the metadata:

```tsx
useUploadFiles({ route: 'upload', api: '/api/survey-upload' })
upload(files, { metadata: { surveyResponseId, surveySessionId } })
```

Reads and deletes outside the upload flow: [s3-helpers.md](s3-helpers.md).

# Better Upload: S3 client and helpers

Use Better Upload for all S3 work. Use `@aws-sdk/client-s3` (`S3Client`, `PutObjectCommand`) only for an operation the helpers lack ([below](#when-raw-aws-sdk-is-justified)).

- **Client factory**: `@better-upload/server/clients` (`aws()`, etc.). One configured instance for the router and the helpers.
- **Browser uploads**: `@better-upload/server` (`Router`, `handleRequest`). Presigned PUT from the browser.
- **Server object ops**: `@better-upload/server/helpers` (`getObject`, `deleteObject`, `presignGetObject`, `putObject`, …).

## Client factory

```ts
// s3Client.server.ts
import { aws } from '@better-upload/server/clients' // also: cloudflare, backblaze, minio, custom

export function getConfiguredS3Client() {
  return aws({
    accessKeyId: process.env.S3_UPLOAD_KEY,
    secretAccessKey: process.env.S3_UPLOAD_SECRET,
    region: S3_REGION,
  })
}
```

Other providers: [helpers-server](https://better-upload.com/docs/helpers-server.mdx).

## Which API

- **Browser and dropzone uploads**: `Router` + `handleRequest` + presigned URLs.
- **Server-side put of a buffer** (email attachment, sync overwrite): `putObject`.
- **Download or stream**: `getObject`, `getObjectBlob`, `getObjectStream`. Inline `<img>` of private uploads goes through a GET API route proxy ([serving-uploads.md](serving-uploads.md)).
- **Delete with the DB record**: `deleteObject`, `deleteObjects`.
- **Signed download link**: `presignGetObject`.
- **Metadata only**: `headObject`.

```ts
import { getObject, deleteObject, presignGetObject, putObject } from '@better-upload/server/helpers'

const s3 = getConfiguredS3Client()
const object = await getObject(s3, { bucket: S3_BUCKET, key })
await deleteObject(s3, { bucket: S3_BUCKET, key })
const url = await presignGetObject(s3, { bucket: S3_BUCKET, key, expiresIn: 3600 })
await putObject(s3, {
  bucket: S3_BUCKET,
  key,
  body: buffer,
  contentType: 'application/pdf',
  metadata: { source: 'emailAttachment' },
})
```

## When raw AWS SDK is justified

Try the helpers first. Add `@aws-sdk/client-s3` with a separate `getAwsSdkS3Client()` only when they lack the operation, for example a Range header on GetObject. Write the reason next to the factory.

Trassenscout has a `getAwsSdkS3Client()` whose comment names Range reads, but no code makes Range reads. Its `S3ServiceException` in `summarizeUpload.server.ts` is only for error typing.

## Object keys and URLs

- Browser uploads get their keys from `generateObjectInfo` in `onBeforeUpload`. Server puts use the shared key helpers.
- Store the key or the full URL through the app URL helper (trassenscout: `getS3Url(key)` in `src/shared/uploads/url.ts`; tilda-geo: `s3VirtualHostedUrl` in `app/src/server/s3VirtualHostedUrl.server.ts`).

Multipart options: [server-router.md](server-router.md).

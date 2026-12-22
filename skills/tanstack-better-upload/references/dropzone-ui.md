# react-dropzone UI

Add `react-dropzone` (`bun add react-dropzone`) only for multi-file drag-and-drop with a progress list. Better Upload ships no dropzone; it exposes the `UploadHookControl` contract. Its [shadcn UploadDropzone](https://better-upload.com/docs/components/upload-dropzone) uses react-dropzone, and FMC apps use a custom styled variant with the same wiring.

## Core wiring

```tsx
import { useId } from 'react'
import { useDropzone } from 'react-dropzone'
import type { UploadHookControl } from '@better-upload/client'

function UploadDropzoneProgress({
  control: { upload, isPending, progresses },
  accept, // client hint; mirrors server fileTypes
  metadata,
  uploadOverride,
}: {
  control: UploadHookControl<true>
  accept?: string
  metadata?: Record<string, unknown>
  uploadOverride?: (...args: Parameters<UploadHookControl<true>['upload']>) => void
}) {
  const { getRootProps, getInputProps, isDragActive, inputRef } = useDropzone({
    onDrop: async (files) => {
      if (files.length > 0) {
        if (uploadOverride) {
          uploadOverride(files, { metadata })
        } else {
          upload(files, { metadata })
        }
      }
      if (inputRef.current) inputRef.current.value = '' // lets the same file be selected again
    },
    noClick: true, // the label opens the picker; a root click would open a second dialog
  })

  const inputProps = getInputProps()
  const inputId = useId()

  return (
    <label {...getRootProps()} htmlFor={inputId}>
      <input {...inputProps} id={inputId} type="file" multiple accept={accept} disabled={isPending} />
      {/* drag overlay when isDragActive */}
      {progresses.map((progress) => (
        <FileUploadItem key={progress.objectInfo.key} progress={progress} />
      ))}
    </label>
  )
}
```

A progress item is uploading (`progress < 1`), `complete` or `failed` (read `progress.error`).

## FMC additions

- Guard `beforeunload` and modal close while `isPending`.
- Hide completed rows automatically; failed rows stay until dismissed.
- Show a spinner overlay when `isPending && progresses.length === 0`.
- Show server messages through the shared `translateServerError`.

## Component stack

```text
UploadDropzone (domain: API path, createUploadRecord, relations)
  └─ UploadDropzoneBase (useUploadFiles, onUploadComplete → DB)
       └─ UploadDropzoneProgress (react-dropzone + progress list)
            └─ wrapped by UploadDropzoneContainer (layout)
```

Domain wrappers such as `SurveyUploadDropzone` and `SupportUploadDropzone` share the base and differ in `api` and server function.

## shadcn or custom

| Approach                                        | When                                                       |
| ----------------------------------------------- | ---------------------------------------------------------- |
| `npx shadcn add @better-upload/upload-dropzone` | New app with shadcn and Tailwind v4 tokens                 |
| Custom `UploadDropzoneProgress`                 | Existing design system (Heroicons, FMC forms, German copy) |

Both take `control` from `useUploadFiles`. The dropzone never calls S3 itself.

## Paste uploads

Feed pasted files into the same `control.upload`: `onPasteCapture` → files from `clipboardData` → `upload(files, { metadata })`.

# Server Functions (TanStack Start)

Upstream: [Server Functions](https://tanstack.com/start/latest/docs/framework/react/guide/server-functions)

Related: [execution-model.md](execution-model.md) · [client-server-boundaries.md](client-server-boundaries.md) (file suffixes, `*Fn` naming) · `tanstack-start-auth` (auth inside handlers) · client mutation wrappers: `tanstack-router-conventions` → `references/router-and-query.md#client-mutations`

## createServerFn

Validate input with `.validator()` (Zod schema or function). The client calls the function with `{ data }`; pass several arguments as one object.

```tsx
import { createServerFn } from '@tanstack/react-start'
import { z } from 'zod'

const schema = z.object({ name: z.string().min(2) })

export const updateNameFn = createServerFn({ method: 'POST' })
  .validator(schema)
  .handler(async ({ data }) => {
    await db.user.update({ where: { id: currentUser.id }, data: { name: data.name } })
    return { ok: true }
  })

// caller
await updateNameFn({ data: { name: 'Jane' } })
```

Loaders call `*Fn` directly. In components, non-form calls go through `useMutation` (`mutationFn` awaits `deleteItemFn({ data: { id } })` and throws on `{ success: false }`). Form submits go through Form `onSubmit`.

## FMC file layout

`*.server.ts` and `*.functions.ts` rules: [client-server-boundaries.md](client-server-boundaries.md).

```
server/profile/
├── queries/getProfile.server.ts
├── mutations/updateProfile.server.ts
└── profile.functions.ts    # updateProfileFn, getProfileFn
```

## Forms and invalidation

- Forms: `onSubmit` → server function → invalidate or redirect. Delete, revoke and import buttons use `useMutation`.
- Pending state: `useTransition` on a native `<form>`; `isSubmitting` with TanStack Form.
- After a write, call `queryClient.invalidateQueries({ queryKey })` for Query data and `router.invalidate()` for loader-only routes. Where (`onSubmit` or `onSuccess`): skill `tanstack-router-conventions` → `references/router-and-query.md#client-mutations`.
- Throw structured validation errors, so the UI can show them per field.

## Auth note

Route `beforeLoad` only shapes page UX; anyone can call a server function directly. Check auth inside every server function handler that needs it (skill `tanstack-start-auth`).

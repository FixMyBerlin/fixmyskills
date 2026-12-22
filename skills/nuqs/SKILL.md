---
name: nuqs
description: >-
  nuqs URL query state for Vite React apps without TanStack Router: useQueryState, parseAs* parsers,
  NuqsAdapter, tests. With TanStack Router use validateSearch instead.
user-invocable: true
---

For the API (parsers, options, testing, troubleshooting), fetch [llms.txt](https://nuqs.dev/llms.txt) or [llms-full.txt](https://nuqs.dev/llms-full.txt). This skill holds only the FMC rules and the gotchas.

## When to use nuqs

| App                                    | URL state                                                              |
| -------------------------------------- | ---------------------------------------------------------------------- |
| Uses TanStack Router (SPA or Start)    | `validateSearch`, see skill `tanstack-router-conventions`. Never nuqs. |
| Vite React app without TanStack Router | nuqs                                                                   |

Put shareable state in the URL with nuqs. Put ephemeral UI state in Zustand (skill `zustand-state-management`).

## Setup

```tsx
import { NuqsAdapter } from 'nuqs/adapters/react' // checked in nuqs 2.9.5
// Tests: NuqsTestingAdapter from 'nuqs/adapters/testing'

createRoot(root).render(
  <NuqsAdapter>
    <App />
  </NuqsAdapter>,
)
```

## Gotchas

1. `clearOnDefault` defaults to `true`: a value equal to its default is removed from the URL. Set `false` only if the param must stay visible.
2. `history` defaults to `'replace'`. Pass `history: 'push'` when the back button should step through changes. `shallow` defaults to `true`.
3. `parseAsJson` takes a runtime validator, such as a Zod schema.
4. nuqs is ESM-only. Import parsers from `nuqs`; the `nuqs/parsers` entry no longer exists.
5. Use `useQueryStates` for params that change together (filters, lat/lng/zoom), so they update the URL once.
6. Debug with `localStorage.debug = 'nuqs'`.

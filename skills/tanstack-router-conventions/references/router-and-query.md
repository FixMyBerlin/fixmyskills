# TanStack Router + Query

Background: [TkDodo — TanStack Router and Query](https://tkdodo.eu/blog/tan-stack-router-and-query), [Router Query integration](https://tanstack.com/router/latest/docs/integrations/query).

## When to use what

- **Shared or refetchable data** (invalidation, window focus, several routes): define `*QueryOptions` once. The loader primes the cache; the component uses `useQuery` / `useSuspenseQuery`.
- **Data for one route, no invalidation** (most admin CRUD): the loader returns serializable data; read it with `routeApi.useLoaderData()`.
- **Redirects, auth, light context:** `beforeLoad`.
- **Join of several Query sources:** prefer a join on the server or API; otherwise see [Derived data](#derived--combined-query-data).
- **Non-form action** (delete, revoke, import, one-shot button): `useMutation` ([below](#client-mutations)).
- **Form submit:** TanStack Form `onSubmit`, not wrapped in `useMutation`.

Read Query-backed data with `useQuery` / `useSuspenseQuery`, not with `useLoaderData` alone. Reason: refetch, invalidation and cache retention need an observer. The loader only primes the cache (`context.queryClient.ensureQueryData(...)` or `prefetchQuery`). Await it only when `head()` or the first paint needs the data. Use `useSuspenseQuery` for blocking UI (with `pendingComponent` / `errorComponent`) and `useQuery` for optional or inline loading.

Loaders return JSON-serializable data. On a Vite SPA they run on the client.

## Router defaults

```ts
createRouter({
  context: { queryClient }, // the same queryClient as QueryClientProvider in the root layout
  defaultPreload: 'intent',
  defaultPreloadStaleTime: 0, // with Query: only Query controls staleness
  trailingSlash: 'never', // plus parseSearch / stringifySearch, see router-search-serialization.md
})
```

## Derived / combined Query data

When the client composes several `*QueryOptions`:

- **Default:** combine in a wrapper hook (separate `useQuery` / `useQueries`, derive with `useMemo`). Export `*QueryOptions` per source. Use `select` only to shape one query's data, not for joins.
- Expensive final reduce that should skip rerenders when unchanged: one `useQueries({ queries, combine })`.
- Many consumers, nothing else needs the raw sources: one `queryOptions` whose `queryFn` does `Promise.all` (loses granular caches; one failure retries all).
- Many consumers, other screens still need the sources: derived `queryFn` calls `queryClient.fetchQuery` per `*QueryOptions`. The derived entry is a **snapshot**: invalidate it yourself when the sources change.

Do not invent a derived QueryCache key unless many consumers share the same expensive join. Prefer a small parent-owned composition over mounting the same derived hook in every list row. See [Combining TanStack Query data](https://www.nop33.com/blog/combining-tanstack-query-data/).

## Client mutations

- Delete, revoke, import, trigger hook, one-shot buttons -> `useMutation`.
- Form submit -> TanStack Form `onSubmit`; do **not** wrap in `useMutation` (`isSubmitting` already tracks pending).
- Use no `useTransition` for deletes or other non-form actions.

`mutationFn` calls the API (or `createServerFn` on Start) and **throws** on `{ success: false }`. `onSuccess`: invalidate Query (+ `router.invalidate()` when loaders need it) and toast. Pass `mutateAsync` into UI that takes a `Promise` (confirm/delete buttons). If the callback is typed `() => Promise<void>` and `mutateAsync` returns a record, wrap: `async () => { await x.mutateAsync(…) }`; do not widen the shared button type.

```tsx
const deleteItem = useMutation({
  mutationFn: async (id: string) => {
    const result = await deleteItemApi(id) // or deleteItemFn({ data: { id } })
    if (!result.success) throw new Error(result.message)
  },
  onSuccess: async () => {
    await queryClient.invalidateQueries({ queryKey: itemsQueryKey })
    await router.invalidate()
    toastSuccess('Deleted.')
  },
})

<ConfirmButton onConfirm={() => deleteItem.mutateAsync(id)} />
```

Start server-fn details and SSR dehydration: `tanstack-start-conventions` (`references/server-functions.md`).

# TypeScript (unslop-code)

Phase 1. Prefer inference. Fix the type at the value, not with a cast.

This phase runs before Zod (Phase 2), so it adds nothing the Zod pass would rewrite: no schemas, no `z.infer` aliases, no GeoJSON interfaces. When the root fix for an `as` is a runtime parse or a GeoJSON helper, leave the `as` with a why-keep and name it for Phase 2 ([zod-audit.md](zod-audit.md)).

Every kept return type or `as` gets a one-line why-keep.

## Return types

Delete explicit return types on functions and methods. If a type is needed, put it in place, on the const or parameter, so the return infers:

```ts
function loadUser(id: string) {
  return db.user.find(id)
}

const spec: LayerSpec = { id, paint }
```

Keep a return type only when the code gets too complex without it: inference yields `any`, an unreadable union, recursion that fails, or a required call signature that will not attach.

## `as`

Delete `as` (including `as unknown as`). Fix the root instead: tighter producer types, a narrowed union, `satisfies`, or (Phase 2) a Zod parse. Keep `as` only for broken library types you cannot patch in this pass.

At an `as` site, prefer `satisfies`: it checks the value and keeps literals, while `as` overrides the type and can hide mistakes.

```ts
// Not
const locale = { Zoom: 'Zoom' } as Record<string, string>
return { id, paint } as LayerSpec

// Yes
const locale = { Zoom: 'Zoom' } satisfies Record<string, string>
return { id, paint } satisfies LayerSpec
```

A type annotation is not a cast. `const locale: Record<string, string> = { Zoom: 'Zoom' }` is fully checked; leave it alone and do not rewrite it to `satisfies`.

Keep `as const` when a literal tuple or object needs it and `satisfies` is not enough (skill `react-dev`, typing notes). A hand-written GeoJSON literal such as `{ type: 'Point' as const, coordinates: [lng, lat] }` is not such a case: the value should come from a helper. Leave it for Phase 2.

## `switch`

Use `switch` instead of `if` / `else if` chains on one discriminant (union, enum, string literal). Cover every variant. Add no `default` and no fake default (`never` assignment, `throw new Error('unreachable')`): the lint rule `'typescript/switch-exhaustiveness-check': 'error'` (skill `tech-stack` → `examples/oxlint.config.mjs`) fails when a new member appears.

```ts
switch (status) {
  case 'idle':
    return null
  case 'ready':
    return view
}
```

A single `if`, or conditions that are not one union, stay `if`.

## Search (give to `Explore`)

```bash
rg -n -g '*.ts' -g '*.tsx' -e '\)\s*:\s*' -e ' as ' -e 'satisfies ' -e 'else if' -e 'switch \(' -e 'default:'
```

Flag `: ReturnType` on functions, `as Foo`, `else if` on a discriminant, and `default:` in switches on unions.

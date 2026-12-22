---
name: user-changelog
description: Write the weekly German end-user changelog in docs/user-changelog.md from Git commits.
user-invocable: true
disable-model-invocation: true
---

# User changelog (end-user release notes)

Each week, summarize the changes since the last run as plain German bullets. List only what end users can see, do or notice. This is not a technical changelog.

The file is `docs/user-changelog.md` in the project (structure: [references/user-changelog.md](references/user-changelog.md)). A monorepo has one file for all packages. Each run prepends a new section at the top. The SHA range lives in the section heading; there is no separate state file.

## Step 1: Start SHA

The start of this run is the `bis` SHA in the top heading:

```bash
grep -m1 '^## Zusammenfassung von' docs/user-changelog.md 2>/dev/null \
  | sed -E 's/.*bis `([^`]+)`.*/\1/'
# empty output → first run: ask the user for the start (a tag, "last 2 weeks", or a SHA); do not guess
```

Shell variables do not survive between tool calls. Paste the printed SHA into Step 2; an empty `<FROM>` in Step 2 makes `git log ..` print nothing, which looks like an empty week.

## Step 2: Commit list

```bash
git log <FROM>.. --no-merges --reverse --format='%h%n%s%n%b%n---'
git rev-parse --short HEAD   # the `bis` SHA of the new heading
```

Oldest first, because follow-up commits for one feature come later and are easier to merge into one bullet. Write the bullets in the same order.

## Step 3: Triage

Decide from subject and body. Open the diff only when the message is unclear, and then only `git show <sha> --stat` or the relevant UI paths.

- **Include:** anything users see, do or understand differently: UI, maps, export, login, noticeable performance, new capability, visible bugfix.
- **Omit:** refactors, tests, types, dependencies (Dependabot), CI, lint, format, internal APIs, migrations with no visible effect, developer docs. Include such a commit only when its message names a user-visible effect.
- Merge commits that describe the same visible change into one bullet.
- Skip topics that an earlier section already covers.

## Step 4: Wording (German)

- Active voice, short, no jargon ("Refactor", "Loader", "PR", package names).
- No direct address (neither du nor Sie): „Karten laden schneller", not „Sie können jetzt …".
- Area prefix when it helps scanning: **Karte:**, **Export:**, **Anmeldung:**. In a monorepo, name the package or surface (**Processing:** for `processing/`).
- Fixes start with `Behoben:` and describe the visible problem, not the broken code.
- No issue or PR numbers, author names or SHAs in bullets.

Examples: [references/examples.md](references/examples.md).

## Step 5: Prepend the section

```markdown
## Zusammenfassung von `def5678` bis `f0a1b2c` (2025-07-07)

- **Karte:** Beim Zoomen bleibt die gewählte Region sichtbar.
- **Export:** GeoJSON-Download enthält wieder alle Eigenschaften.
- Behoben: Nach dem Abmelden wurde die Karte nicht aktualisiert.
```

The date is the run date. With no relevant commits, still add the section with the single bullet `Keine nutzerrelevanten Änderungen in diesem Zeitraum.`, so the next run starts at the right SHA.

When the file grows too long, move older sections to `docs/archive/user-changelog-YYYY.md`. The top section stays as the anchor for the next run.

## Step 6: Commit

Commit or push only when the user asks. Then follow skill `clean-commits`, with an English message:

```
Dev: Update user changelog

Summary def5678..f0a1b2c
```

## Related

- skill `clean-commits`: `bun run check` and the commit
- skill `review-dependabot`: its commits are not user changes

---
name: decision-log
description: >-
  Record a weighed decision (algorithm, threshold, data source, model) in
  docs/decisions/. Use when the user says "halte die Entscheidung fest",
  "richte decision-log hier ein" or asks "warum haben wir …".
user-invocable: true
---

# Decision log

Commit messages (skill `clean-commits`) say what changed, not which options we
weighed and why one won. In data science projects that is what we need months
later. So every such decision gets a file in `docs/decisions/`, one per topic,
named `NNNN-topic.md` with the next free number (`0002-gap-detection.md`).

The skill applies only where the project's `CLAUDE.md` names it. To set a
project up, run `bash ${CLAUDE_SKILL_DIR}/scripts/setup.sh [module-folder]`.
It adds the line to `CLAUDE.md` and creates the empty index, in the folder
you run it from (the repo root for the whole repo). Pass a module folder
(e.g. `planning-worker/flaechenfinder`, relative to the current folder) to
scope the line and the folders to that module.

## What to record

Record a topic once more than one option was seriously weighed: method,
threshold, parameter, data source, model, metric, evaluation setup, or an
architecture choice that is hard to reverse.

Write or update the file before the work on that topic is closed: at the
latest with the commits that wrap it up, or when the conversation moves on to
another topic. While the code is still changing, the file can wait.

Each file gives the question, the options with their evidence (numbers, data
set, commit, and the command that produced them), the decision, the reason,
what would make us revisit it, and the scripts and commits it affects. It is
in English and links raw research in `docs/research/` instead of copying it.
Follow the existing files; for the first one, read
[template.md](template.md).

Link an issue only when people need to discuss the decision there.

## When a decision changes

Same topic, same file. Rewrite Decision and Reason to the current state, keep
the old decision under Options with the result that made us drop it, and add a
dated line under History: what changed, why, which commit. The file then reads
as today's decision, and its history needs no `git log`.

A topic that no longer exists (the feature was removed) gets
`Status: obsolete` and one line why, on the `Decided:` line at the top of the
file (`Decided: 2026-11-20 · Status: obsolete (feature removed)`).

## Index

`docs/decisions/README.md` lists every file as one bullet with the current
decision:

```md
- [0002 Gap detection](0002-gap-detection.md): variant A, chains up to 400 m (changed 2026-12-11)
```

Update the bullet whenever the decision changes.

## Commits

A commit that puts a decision into code names the file in its body:
`Decision: docs/decisions/0002-gap-detection.md`.

## "Why did we …?"

Answer from the index and the file, with its number. No file → say so, look
in `docs/research/`, `git log` and the code, and offer to record what you
find.

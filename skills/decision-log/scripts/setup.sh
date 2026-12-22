#!/usr/bin/env bash
# Turn on skill decision-log: add the line to CLAUDE.md and create the empty index.
# Usage: setup.sh [module-folder]. Works in the current folder, or in the given
# module folder (relative to the current folder). Run from the repo root for the whole repo.
set -euo pipefail

cd "${1:-.}"
prefix="$(git rev-parse --show-prefix)"
line="- Decisions: when we weigh more than one option for an algorithm, threshold, data source or model, record it with skill \`decision-log\` in \`${prefix}docs/decisions/\`. Raw research goes to \`${prefix}docs/research/\`."

if grep -qs 'decision-log' CLAUDE.md; then
  echo "${prefix}CLAUDE.md already names decision-log"
else
  if [ -s CLAUDE.md ] && [ -n "$(tail -c1 CLAUDE.md)" ]; then echo >>CLAUDE.md; fi
  echo "$line" >>CLAUDE.md
  echo "Added the line to ${prefix}CLAUDE.md"
fi

mkdir -p docs/decisions
if [ ! -e docs/decisions/README.md ]; then
  printf '# Decisions\n\n' >docs/decisions/README.md
  echo "Created ${prefix}docs/decisions/README.md"
fi

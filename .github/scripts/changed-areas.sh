#!/usr/bin/env bash
# Decide which CI jobs a change needs (#17). Reads changed file paths, one per line, on stdin.
# Prints GitHub Actions outputs:
#   services=<JSON list of service directories to test>
#   frontend=true|false
# Usage: git diff --name-only <base> HEAD | changed-areas.sh     (a pull request)
#        changed-areas.sh --all < /dev/null                     (a push to main: test everything)
# A change to .github/ also tests everything, because it can change how any job runs.
# The docs job isn't decided here: it always runs (under a second).
set -euo pipefail

# Adding a service: add it here, and to SERVICES in .github/tests/ci-workflow.test.sh.
SERVICES=(src/marketing/bff-blog src/store/bff-inventory src/store/create-order-command src/store/create-order-audit)
FRONTEND=src/store/frontend

all=false
[ "${1:-}" = "--all" ] && all=true

paths=$(cat)
changed() { [ "$all" = true ] || printf '%s\n' "$paths" | grep -q "^$1/"; }
printf '%s\n' "$paths" | grep -q '^\.github/' && all=true

list=""
for s in "${SERVICES[@]}"; do
  changed "$s" && list="$list\"$s\","
done
echo "services=[${list%,}]"
if changed "$FRONTEND"; then echo "frontend=true"; else echo "frontend=false"; fi

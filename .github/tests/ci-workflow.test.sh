#!/usr/bin/env bash
# Tests for #17: CI builds and tests the platform on every pull request to main.
# They read the workflow, its scripts and the repo, so CI's own rules are checked by CI.
# Run from anywhere: bash .github/tests/ci-workflow.test.sh
set -uo pipefail
cd "$(dirname "$0")/../.."

fails=0
pass() { printf '  ok    %s\n' "$1"; }
fail() { printf '  FAIL  %s: %s\n' "$1" "$2"; fails=$((fails + 1)); }

# The Spring Boot services CI tests, one matrix entry each.
SERVICES=(src/marketing/bff-blog src/store/bff-inventory src/store/create-order-command src/store/create-order-audit)

# F2: CI runs ./gradlew, so every wrapper must be committed executable (mode 100755).
# On main@13e1ef1 all four were 100644: ./gradlew exited 126 on a clean checkout.
test_gradlew_executable() {
  local t=test_gradlew_executable d mode bad=""
  for d in "${SERVICES[@]}"; do
    mode=$(git ls-files -s -- "$d/gradlew" | cut -d' ' -f1)
    [ "$mode" = "100755" ] || bad="$bad $d/gradlew is ${mode:-missing}"
  done
  if [ -z "$bad" ]; then pass "$t"; else fail "$t" "$bad"; fi
}

echo "CI workflow tests (#17)"
test_gradlew_executable
echo
if [ "$fails" -eq 0 ]; then echo "PASS: all tests"; else echo "FAIL: $fails test(s)"; fi
exit $((fails > 0))

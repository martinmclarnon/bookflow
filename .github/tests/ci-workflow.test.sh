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

WF=.github/workflows/ci.yml
AREAS=.github/scripts/changed-areas.sh
SUMMARY=.github/scripts/ci-summary.sh

# block <file> <start-regex>: prints the lines from the start line up to (not including)
# the next line at the same or lower indentation. Used to read one job or one top-level key.
block() {
  awk -v re="$2" '
    !on && $0 ~ re { on=1; match($0, /^ */); ind=RLENGTH; print; next }
    on { match($0, /^ */); if ($0 !~ /^ *$/ && RLENGTH <= ind) exit; print }
  ' "$1"
}

# has_all <test> <text> <pattern>...: every extended regex must appear in text
has_all() {
  local t="$1" text="$2" p missing=""; shift 2
  for p in "$@"; do printf '%s\n' "$text" | grep -qE -- "$p" || missing="$missing [$p]"; done
  if [ -z "$missing" ]; then pass "$t"; else fail "$t" "missing$missing"; fi
}

need_wf() { [ -f "$WF" ] || { fail "$1" "missing $WF"; return 1; }; }

# ── Security ────────────────────────────────────────────────────────────────
# SEC1: read-only token at workflow level; no job asks for more.
test_permissions_read_only() {
  local t=test_permissions_read_only; need_wf $t || return
  local top; top=$(block "$WF" '^permissions:')
  if [ "$(printf '%s\n' "$top" | tr -d ' ')" != "$(printf 'permissions:\ncontents:read')" ]; then
    fail "$t" "top-level permissions must be exactly 'contents: read'"
  elif [ "$(grep -cE '^ *permissions:' "$WF")" != 1 ]; then fail "$t" "a job sets its own permissions"
  elif grep -qE ':\s*write' "$WF"; then fail "$t" "write access granted"
  else pass "$t"; fi
}

# SEC2: fork code never runs with secrets or a write token.
test_no_pull_request_target() {
  local t=test_no_pull_request_target; need_wf $t || return
  # Comment lines are ignored, so the workflow can explain why it doesn't use it.
  if grep -vE '^\s*#' "$WF" | grep -q 'pull_request_target'; then fail "$t" "uses pull_request_target"; else pass "$t"; fi
}

# SEC3: every action pinned to a full commit SHA, with its version as a comment.
test_actions_pinned_to_sha() {
  local t=test_actions_pinned_to_sha bad; need_wf $t || return
  grep -qE '^\s*-?\s*uses:' "$WF" || { fail "$t" "no actions found"; return; }
  bad=$(grep -nE '^\s*-?\s*uses:' "$WF" | grep -vE 'uses: [A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+@[0-9a-f]{40} # v[0-9]')
  if [ -z "$bad" ]; then pass "$t"; else fail "$t" "not pinned: $bad"; fi
}

# SEC4: no secrets, and no token beyond the default read-only one.
test_no_secrets_referenced() {
  local t=test_no_secrets_referenced; need_wf $t || return
  if grep -nE 'secrets\.|github\.token' "$WF"; then fail "$t" "references a secret or token"; else pass "$t"; fi
}

# SEC4 (injection): text from the event (titles, branch names) never goes straight into a script.
# github.event values may appear only as an env: value or the concurrency group.
test_no_event_text_in_scripts() {
  local t=test_no_event_text_in_scripts bad; need_wf $t || return
  bad=$(grep -nE '\$\{\{ *github\.event\.' "$WF" | grep -vE '^[0-9]+:\s+([A-Z_]+|group):')
  if [ -z "$bad" ]; then pass "$t"; else fail "$t" "event data outside env/group: $bad"; fi
}

# ── Performance ─────────────────────────────────────────────────────────────
# PERF1: a new push to a PR cancels its older run; pushes to main are never cancelled.
test_concurrency_cancels_superseded() {
  local t=test_concurrency_cancels_superseded; need_wf $t || return
  has_all $t "$(block "$WF" '^concurrency:')" \
    'group: ci-\$\{\{ github\.event\.pull_request\.number \|\| github\.ref \}\}' \
    "cancel-in-progress: \\$\\{\\{ github\\.event_name == 'pull_request' \\}\\}"
}

# PERF2: Gradle (per job) and npm dependencies are cached.
# Gradle uses the open-source (MIT) basic cache provider. The default, "enhanced", is a closed-source
# component under Gradle's separate terms of use, which nobody has agreed to for this repo.
# Pull request builds only read the Gradle cache; pushes to main write it (setup-gradle's default).
test_dependency_caching() {
  local t=test_dependency_caching; need_wf $t || return
  has_all $t "$(cat "$WF")" 'uses: gradle/actions/setup-gradle@' 'cache-provider: basic' 'cache: npm' \
    'cache-dependency-path: src/store/frontend/package-lock\.json'
}

# ── Functional ──────────────────────────────────────────────────────────────
# F1: pull requests to main and pushes to main; nothing else.
test_triggers_target_main_only() {
  local t=test_triggers_target_main_only; need_wf $t || return
  local got want
  got=$(block "$WF" '^on:' | sed 's/ *#.*//' | tr -d ' ' | grep -v '^$')
  want=$(printf '%s\n' 'on:' 'pull_request:' 'branches:[main]' 'types:[opened,synchronize,reopened,ready_for_review]' 'push:' 'branches:[main]')
  if [ "$got" = "$want" ]; then pass "$t"; else fail "$t" "triggers are: $(echo $got)"; fi
}

# F2: each service runs its Gradle tests in a matrix; the frontend builds with the Dockerfile's Node.
test_service_matrix_and_frontend() {
  local t=test_service_matrix_and_frontend; need_wf $t || return
  has_all $t "$(block "$WF" '^  services:')$(block "$WF" '^  frontend:')" \
    'dir: \$\{\{ fromJSON\(needs\.changes\.outputs\.services\) \}\}' 'fail-fast: false' \
    'java-version: "17"' 'run: \./gradlew test execute-bdd-tests' \
    'node-version: "24"' 'run: npm ci && npm run build'
}

# F3: the docs job has full history (#64) and runs both test suites.
test_docs_job_full_history() {
  local t=test_docs_job_full_history; need_wf $t || return
  has_all $t "$(block "$WF" '^  docs:')" 'fetch-depth: 0' \
    'bash docs/tests/operating-model\.test\.sh' 'bash \.github/tests/ci-workflow\.test\.sh'
}

# #78 (A6): the docs job runs the AI reviewer test set and scorer tests on every pull request.
test_docs_job_runs_ai_review_score_tests() {
  local t=test_docs_job_runs_ai_review_score_tests; need_wf $t || return
  has_all $t "$(block "$WF" '^  docs:')" 'run: bash \.github/tests/ai-review-score\.test\.sh'
}

# F4: ci-passed always runs and waits for every other job, so one required check (#68) covers them all.
# #67: a new analysis job must be added to ci-passed's needs, or this fails.
test_ci_passed_always_runs() {
  local t=test_ci_passed_always_runs; need_wf $t || return
  local cp jobs j missing=""
  cp=$(block "$WF" '^  ci-passed:')
  [ -n "$cp" ] || { fail "$t" "no ci-passed job"; return; }
  jobs=$(block "$WF" '^jobs:' | grep -E '^  [a-z][a-z0-9_-]*:' | sed -E 's/^  ([^:]+):.*/\1/' | grep -vx ci-passed)
  for j in $jobs; do printf '%s\n' "$cp" | grep -qE "needs: \[.*\b$j\b.*\]" || missing="$missing $j"; done
  if ! printf '%s\n' "$cp" | grep -qE 'if: always\(\)'; then fail "$t" "ci-passed lacks 'if: always()'"
  elif [ -n "$missing" ]; then fail "$t" "ci-passed doesn't need:$missing"
  else pass "$t"; fi
}

# F4: which jobs a change needs (unit tests for changed-areas.sh).
# areas_case <name> <expected output> [--all] <<< paths
areas_case() {
  local t="test_changed_areas_$1" want="$2" got; shift 2
  [ -x "$AREAS" ] || { fail "$t" "missing or not executable: $AREAS"; cat >/dev/null; return; }
  got=$("$AREAS" "$@")
  if [ "$got" = "$want" ]; then pass "$t"; else fail "$t" "got [$got] want [$want]"; fi
}

ALL_SERVICES='services=["src/marketing/bff-blog","src/store/bff-inventory","src/store/create-order-command","src/store/create-order-audit"]'

test_changed_areas() {
  areas_case marketing_only $'services=["src/marketing/bff-blog"]\nfrontend=false' \
    <<< $'src/marketing/bff-blog/src/main/kotlin/App.kt\nsrc/marketing/bff-blog/README.md'
  areas_case frontend_only $'services=[]\nfrontend=true' <<< 'src/store/frontend/src/App.vue'
  areas_case one_store_service $'services=["src/store/create-order-command"]\nfrontend=false' \
    <<< 'src/store/create-order-command/build.gradle.kts'
  areas_case docs_only $'services=[]\nfrontend=false' <<< $'docs/README.md\nREADME.md'
  areas_case workflow_runs_all "$ALL_SERVICES"$'\nfrontend=true' <<< '.github/workflows/ci.yml'
  areas_case push_runs_all "$ALL_SERVICES"$'\nfrontend=true' --all < /dev/null
  areas_case nothing_changed $'services=[]\nfrontend=false' < /dev/null
  areas_case similar_prefix_ignored $'services=[]\nfrontend=false' <<< 'src/store/bff-inventory-old/x.kt'
}

# The script's service list must be the same as the one CI is expected to test.
test_changed_areas_lists_every_service() {
  local t=test_changed_areas_lists_every_service want
  [ -x "$AREAS" ] || { fail "$t" "missing $AREAS"; return; }
  want=$(printf '"%s",' "${SERVICES[@]}"); want="services=[${want%,}]"
  if [ "$("$AREAS" --all < /dev/null | head -1)" = "$want" ]; then pass "$t"; else fail "$t" "service list differs from $want"; fi
}

# F5: ci-passed fails if any job failed or was cancelled, and names it (unit tests for ci-summary.sh).
# summary_case <name> <expected exit> <expected output regex> <needs JSON>
summary_case() {
  local t="test_ci_summary_$1" want_rc="$2" want_out="$3" out rc
  [ -x "$SUMMARY" ] || { fail "$t" "missing or not executable: $SUMMARY"; return; }
  out=$(NEEDS="$4" "$SUMMARY" 2>&1); rc=$?
  if [ "$rc" != "$want_rc" ]; then fail "$t" "exit $rc, want $want_rc: $out"
  elif ! printf '%s\n' "$out" | grep -qE -- "$want_out"; then fail "$t" "output lacks [$want_out]: $out"
  else pass "$t"; fi
}

test_ci_summary() {
  summary_case all_passed 0 'all jobs passed' \
    '{"changes":{"result":"success"},"services":{"result":"success"},"frontend":{"result":"success"},"docs":{"result":"success"}}'
  summary_case skipped_counts_as_passed 0 'skipped: frontend' \
    '{"changes":{"result":"success"},"services":{"result":"success"},"frontend":{"result":"skipped"},"docs":{"result":"success"}}'
  summary_case failure_named 1 'failed: services' \
    '{"changes":{"result":"success"},"services":{"result":"failure"},"frontend":{"result":"skipped"},"docs":{"result":"success"}}'
  summary_case cancelled_fails 1 'cancelled: docs' \
    '{"changes":{"result":"success"},"services":{"result":"success"},"frontend":{"result":"success"},"docs":{"result":"cancelled"}}'
  summary_case changes_failed_so_rest_skipped 1 'failed: changes' \
    '{"changes":{"result":"failure"},"services":{"result":"skipped"},"frontend":{"result":"skipped"},"docs":{"result":"success"}}'
  summary_case no_jobs_fails 1 'no job results' '{}'
  summary_case bad_json_fails 1 'cannot read' 'not json'
}

echo "CI workflow tests (#17)"
test_gradlew_executable
test_permissions_read_only
test_no_pull_request_target
test_actions_pinned_to_sha
test_no_secrets_referenced
test_no_event_text_in_scripts
test_concurrency_cancels_superseded
test_dependency_caching
test_triggers_target_main_only
test_service_matrix_and_frontend
test_docs_job_full_history
test_docs_job_runs_ai_review_score_tests
test_ci_passed_always_runs
test_changed_areas
test_changed_areas_lists_every_service
test_ci_summary
echo
if [ "$fails" -eq 0 ]; then echo "PASS: all tests"; else echo "FAIL: $fails test(s)"; fi
exit $((fails > 0))

#!/usr/bin/env bash
# Tests for #57: the operating model is documented in the repo.
# Each test checks that a document states a rule the team depends on.
# Run from the repo root: bash docs/tests/operating-model.test.sh
set -uo pipefail
cd "$(dirname "$0")/../.."

fails=0
pass() { printf '  ok    %s\n' "$1"; }
fail() { printf '  FAIL  %s: %s\n' "$1" "$2"; fails=$((fails + 1)); }

# has <test> <file> <pattern>...: every pattern (case-insensitive, extended regex) must appear in file
has() {
  local t="$1" f="$2"; shift 2
  [ -f "$f" ] || { fail "$t" "missing $f"; return; }
  local p missing=""
  for p in "$@"; do grep -qiE -- "$p" "$f" || missing="$missing [$p]"; done
  if [ -z "$missing" ]; then pass "$t ($f)"; else fail "$t" "$f lacks$missing"; fi
}

test_structure() {
  local d missing=""
  for d in operating-model flow-control change-requests change-safety/plans-of-action \
           deployment-recovery/runbooks runtime-truth market product requirements architecture platforms postmortems; do
    [ -d "docs/$d" ] || missing="$missing $d"
  done
  if [ -z "$missing" ]; then pass "test_structure"; else fail "test_structure" "missing:$missing"; fi
}

test_readme_maps_existing_docs() {
  has test_readme_maps_existing_docs docs/README.md \
    'EVENT_MAP\.md' 'PEDAGOGICAL_SMELLS\.md' 'architectural-decision-records' 'c4-diagrams' 'events/' 'grafana/dashboards'
}

test_dor() {
  has test_dor docs/flow-control/definition-of-ready.md \
    'Knowledge Persistence' 'Runtime Truth' 'baseline' 'context of change' \
    'Given' 'spans' 'metrics' 'logs' 'SLI' 'SLO' 'dashboard' \
    'roll(ed)? back' 'RTO' 'ADR' 'C4' 'exception' 'will not start|may not start'
}

test_dod() {
  has test_dod docs/change-safety/definition-of-done.md \
    'plan of action' 'committed' 'test' 'OpenTelemetry' 'SLO' 'SLI' 'dashboard JSON' 'ADR' 'C4' 'roll(ed)? back'
}

test_review_checklist() {
  has test_review_checklist docs/change-safety/code-review-checklist.md \
    'SRE' 'SLA' 'SLO' 'SLI' 'why' 'spans' 'metrics' 'logs' 'dashboard JSON' 'exception' 'plan of action'
}

test_recovery_plan() {
  has test_recovery_plan docs/deployment-recovery/recovery-plan.md \
    'RTO' 'RPO' '60 minutes' 'KPI' 'total loss|complete loss' 'GHCR' 'private' 'Current position'
}

test_adr_0003() {
  has test_adr_0003 architectural-decision-records/ADR-0003.md \
    'operating model' 'Context' 'Decision' 'Consequences' 'Fitness function'
}

# The sections every plan of action must contain (docs/change-safety/plans-of-action/README.md)
PLAN_SECTIONS=('Task brief|## Brief' 'Plan of action|## Steps' '## Engineering decisions'
  '### TDD' '### SRP' '### KISS' '### YAGNI' '### O11y' '### Secure' '### Scalable' '### Performant' '### NFRs'
  '### In scope' '### Not in scope' '## Environment data' 'Example' 'Definition of Done evidence' 'Knowledge updates' 'Raising capability')

test_plan_format_documented() {
  has test_plan_format_documented docs/change-safety/plans-of-action/README.md \
    'committed with' 'task brief' 'plan of action' 'TDD' 'SRP' 'KISS' 'YAGNI' 'O11y' 'Secure' 'Scalable' 'Performant' 'NFRs' \
    'In scope' 'Not in scope' 'Environment data' 'concrete example' 'In Progress' 'Done'
}

test_plan_present() {
  has test_plan_present docs/change-safety/plans-of-action/develop-57-operating-model-docs.md "${PLAN_SECTIONS[@]}"
}

test_links_resolve() {
  # Every relative markdown link in docs/ must point at a file or folder that exists.
  local f link target broken=""
  while IFS= read -r f; do
    while IFS= read -r link; do
      case "$link" in http*|\#*|mailto:*) continue ;; esac
      target="$(dirname "$f")/${link%%#*}"
      [ -e "$target" ] || broken="$broken $f->$link"
    done < <(grep -oE '\]\([^)]+\)' "$f" | sed -E 's/^\]\(//; s/\)$//')
  done < <(find docs -name '*.md' -not -name '_template.md')
  if [ -z "$broken" ]; then pass "test_links_resolve"; else fail "test_links_resolve" "broken:$broken"; fi
}

echo "Operating model documentation tests (#57)"
test_structure
test_readme_maps_existing_docs
test_dor
test_dod
test_review_checklist
test_recovery_plan
test_adr_0003
test_plan_format_documented
test_plan_present
test_links_resolve
echo
if [ "$fails" -eq 0 ]; then echo "PASS: all tests"; else echo "FAIL: $fails test(s)"; fi
exit $((fails > 0))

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
    'In scope' 'Not in scope' 'Environment data' 'concrete example' 'In Progress' 'Done' \
    '## Citing evidence' 'pull request number' 'reachable from .main.'
}

test_plan_present() {
  has test_plan_present docs/change-safety/plans-of-action/develop-57-operating-model-docs.md "${PLAN_SECTIONS[@]}"
}

# ── Cited commits (#64) ───────────────────────────────────────────────────────
# A plan or ADR may cite a commit only if it is on main. Rebase and squash merges give a
# branch's commits new hashes, so a hash cited before merge stops resolving once the branch
# objects are gone. Existence isn't enough: a local clone can still hold a deleted branch's
# commits, so the check is reachability from main.

NON_CITATIONS=docs/tests/known-non-citations.txt

# Prints "file:line:hash" for every hash-like word in plans, ADRs and other docs:
# a whole word of 7-40 lowercase hex characters with at least one digit and one letter.
# Only tokens matching that pattern reach git, so document text can't inject options.
hash_candidates() {
  local f line tok
  find docs architectural-decision-records -name '*.md' -not -name '_template.md' | sort | while IFS= read -r f; do
    grep -noE '\b[0-9a-f]{7,40}\b' "$f" | while IFS=: read -r line tok; do
      case "$tok" in *[0-9]*) ;; *) continue ;; esac
      case "$tok" in *[a-f]*) ;; *) continue ;; esac
      printf '%s:%s:%s\n' "$f" "$line" "$tok"
    done
  done | sort -u
}

# True if this hash may be named in this file: listed in the allowlist as mentioned on purpose,
# not cited as evidence. Scoped to one file, so an entry can't hide the same hash cited elsewhere.
is_non_citation() {
  local h="$1" file="$2" lh lf rest
  [ -f "$NON_CITATIONS" ] || return 1
  while read -r lh lf rest; do
    [ "$lh" = "$h" ] && [ "$lf" = "$file" ] && return 0
  done < "$NON_CITATIONS"
  return 1
}

test_cited_commits_on_main() {
  local t=test_cited_commits_on_main base f line h bad=""
  if [ "$(git rev-parse --is-shallow-repository 2>/dev/null)" = "true" ]; then
    fail "$t" "needs full history (fetch-depth: 0); this clone is shallow, so cited commits can't be checked"; return
  fi
  base=origin/main
  git rev-parse -q --verify "$base^{commit}" >/dev/null || base=main
  git rev-parse -q --verify "$base^{commit}" >/dev/null || { fail "$t" "no origin/main or main to check against"; return; }
  while IFS=: read -r f line h; do
    is_non_citation "$h" "$f" && continue
    git merge-base --is-ancestor "$h" "$base" 2>/dev/null || bad="$bad
        $f:$line $h is not on $base. Cite the PR, or the commit's hash on main."
  done < <(hash_candidates)
  if [ -z "$bad" ]; then pass "$t"; else fail "$t" "$bad"; fi
}

test_non_citations_have_reasons() {
  local t=test_non_citations_have_reasons bad="" h file reason
  [ -f "$NON_CITATIONS" ] || { fail "$t" "missing $NON_CITATIONS"; return; }
  while read -r h file reason; do
    case "$h" in ''|\#*) continue ;; esac
    if ! printf '%s' "$h" | grep -qE '^[0-9a-f]{7,40}$'; then bad="$bad [$h: not a hash]"
    elif [ ! -f "$file" ]; then bad="$bad [$h: file '$file' doesn't exist]"
    elif [ -z "$reason" ]; then bad="$bad [$h: no reason]"; fi
  done < "$NON_CITATIONS"
  if [ -z "$bad" ]; then pass "$t"; else fail "$t" "allowlist lines need '<hash>  <file>  <reason>':$bad"; fi
}

test_57_done_exception_recorded() {
  has test_57_done_exception_recorded docs/change-safety/plans-of-action/develop-57-operating-model-docs.md \
    'Done.*documented exception|documented exception.*Done' 'PR #63' 'Product Owner'
}

# ── CI (#17) ──────────────────────────────────────────────────────────────────
test_adr_0004() {
  has test_adr_0004 architectural-decision-records/ADR-0004.md \
    'Context' 'Options considered' 'Decision' 'Consequences' 'Fitness function' \
    'ci-passed' '#68' '#67' 'pull_request_target' 'exception'
}

# F6: the first dx:ci-duration values are recorded, with where they came from.
test_ci_duration_recorded() {
  local t=test_ci_duration_recorded row
  row=$(grep -E '^\| `dx:ci-duration`' docs/runtime-truth/slos.md)
  if [ -z "$row" ]; then fail "$t" "no dx:ci-duration row"
  elif printf '%s' "$row" | grep -q 'no CI'; then fail "$t" "still says 'no CI'"
  elif ! printf '%s' "$row" | grep -qE 'p50 [0-9]+ min [0-9]+ s'; then fail "$t" "no p50 value (as 'p50 <m> min <s> s')"
  elif ! printf '%s' "$row" | grep -q 'gh run list'; then fail "$t" "source (gh run list) not stated"
  else pass "$t"; fi
}

# ── Security policy and triage (#70) ──────────────────────────────────────────
# Patterns are anchored to the line that states each rule, so unrelated text elsewhere can't satisfy them
# (tightened after the second-model review).

# SEC1: what a researcher needs, and the response times the Product Owner set (2026-12-03).
test_security_policy() {
  has test_security_policy docs/SECURITY.md \
    '^## Supported versions' '^Only the `main` branch is supported' \
    '^Report it privately' '^\*\*https://github\.com/martinmclarnon/bookflow/security/advisories/new\*\*$' \
    'never[^.]{0,30}public issue' \
    'acknowledge.*\*\*5 working days\*\*' 'assess.*\*\*15 working days\*\*' \
    'fix it through a normal pull request' 'publish the security advisory' \
    'tell you the planned fix date.*deadline by severity'
}

# F1, F2: where findings live, who triages, how fast, how to dismiss, and from when.
test_security_triage_rules() {
  has test_security_triage_rules docs/change-safety/analysis-rules.md \
    '^## Security findings' '^\*\*Where they live:\*\*.*Security tab' '^\*\*Who triages:\*\* the maintainer, in the DevSecOps role' \
    '\| *Critical *\| *14 days' '\| *High *\| *30 days' '\| *Medium \(GitHub: moderate\) *\| *90 days' '\| *Low *\|.*next dependency refresh' \
    '^\*\*Dismissing a finding:\*\*.*reason for that alert type.*comment.*links the story or decision' \
    '^\*\*Outside reports:\*\*.*accepted.*same deadlines.*counted from the day the report is accepted' \
    '^\*\*From when:\*\*.*alerts opened after #70 merges.*were open before that.*are triaged by \[#74\]' \
    '^\*\*Status: Partly tailored\.\*\*.*tool table below is still the generic template.*#67'
}

# F3: knowledge lives only in this repository, never in the wiki; SECURITY.md is on the map.
test_readme_knowledge_only_in_repo() {
  has test_readme_knowledge_only_in_repo docs/README.md \
    '^[0-9]+\. \*\*Knowledge lives only in this repository\*\*.*never in the GitHub Wiki.*Wiki is disabled.*skip pull requests' \
    '^\| \[SECURITY\.md\]\(SECURITY\.md\) \|'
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

# ── AI reviewer design (#77, E11) ──────────────────────────────────────────────
# Each guardrail is anchored to the line of ADR-0005 that states it, so weakening the rule fails CI.
# Tightened after the second-model review (2026-12-03): one pattern per rule line, closed where a list could grow.
ADR5=architectural-decision-records/ADR-0005.md

# K1: the decision, the pinned model with explicit effort, and the rerun rule.
test_adr_0005_decision() {
  has test_adr_0005_decision "$ADR5" \
    '^## Context' '^## Options considered' '^## Decision' '^## Consequences' '^## Fitness functions' \
    '^- \*\*Model:\*\* `claude-opus-5-5`.*pinned by its exact ID.*effort.*set explicitly' \
    '^- \*\*Rerun rule:\*\*.*model, prompt or effort.*test set.*#78'
}

# K1: shadow mode, in its own workflow, never required, never blocking.
test_adr_0005_shadow_mode() {
  has test_adr_0005_shadow_mode "$ADR5" \
    '^- \*\*Shadow mode:\*\*.*job summary only.*never a required check.*never blocks a merge' \
    '^- \*\*Separate workflow:\*\*.*`\.github/workflows/ai-review\.yml`.*`ci\.yml`.*unchanged' \
    '^- \*\*Never required:\*\*.*ruleset.*only `ci-passed`.*#68' \
    '^- \*\*Size and time limits:\*\*.*diff.*time'
}

# K1: the off switch, and how forks and Dependabot are detected.
test_adr_0005_off_switch() {
  has test_adr_0005_off_switch "$ADR5" \
    '^- \*\*Off switch:\*\*.*`AI_REVIEW_ENABLED`.*only when it is exactly `true`.*shown as skipped' \
    '^- \*\*Skipped:\*\*.*forks.*Dependabot.*`github\.event\.pull_request\.head\.repo\.full_name`'
}

# K1: what the reviewer may see, run and write, with which permissions and trigger.
test_adr_0005_data_boundary() {
  has test_adr_0005_data_boundary "$ADR5" \
    '^- \*\*Data sent:\*\* only the pull request.s diff and the files under `docs/` from the base branch\.$' \
    '^- \*\*Never sent:\*\*.*secrets.*environment values.*CI logs' \
    '^- \*\*Executes nothing:\*\*.*nothing from the pull request.s checkout' \
    '^- \*\*Permissions:\*\*.*`contents: read`' \
    '^- \*\*Trigger:\*\*.*`pull_request`.*never `pull_request_target`' \
    '^- \*\*Untrusted input:\*\*.*no tools.*no write access' \
    '^- \*\*Output handling:\*\*.*`\$GITHUB_STEP_SUMMARY`.*never.*stdout.*`\$GITHUB_OUTPUT`.*never executed' \
    '^- \*\*Telemetry:\*\*.*prompt and response content is never recorded'
}

# K1: the API key's protection, and the risk that remains.
test_adr_0005_key_protection() {
  has test_adr_0005_key_protection "$ADR5" \
    '^- \*\*API key:\*\*.*dedicated.*hard.*spend cap.*rotat' \
    '^- \*\*Environment:\*\*.*`ai-review`.*approval.*`\.github/`' \
    '^  - \*\*Write-access collaborators:\*\*.*key' \
    '^  - \*\*Secrets in a diff:\*\*.*#67'
}

# K1: refusals and failures are "no review", with no fallback to an unproven model.
test_adr_0005_refusals() {
  has test_adr_0005_refusals "$ADR5" \
    '^- \*\*Refusals and failures:\*\*.*"no review".*no fallback to a model that has not passed the test set'
}

# K2 (refined 2026-12-03): ADR-0005 is linked from c4.md and from ADR-0004's Consequences.
test_adr_0005_linked() {
  has test_adr_0005_linked docs/architecture/c4.md '\]\(\.\./\.\./architectural-decision-records/ADR-0005\.md\)'
  has test_adr_0005_linked architectural-decision-records/ADR-0004.md \
    '^- \*\*AI reviewer:\*\*.*\]\(ADR-0005\.md\).*separate workflow.*contracts.*unchanged'
}

# K3: c4.md records the Claude API as an external system used by CI, pending #59.
test_c4_records_claude_api() {
  has test_c4_records_claude_api docs/architecture/c4.md \
    '^\*\*External system: Claude API\*\*.*CI.*AI reviewer.*#59'
}

# The docs-only exception for #77, and the term the ADR introduces.
test_77_exception_recorded() {
  has test_77_exception_recorded docs/runtime-truth/telemetry-standard.md \
    '^\| 2026-12-03 \| \[#77\].*\| All signals \| Documentation only.*\| Product Owner, 2026-12-03'
  has test_77_exception_recorded docs/requirements/glossary.md \
    '^\| Shadow mode \|.*advice only.*never blocks.*never approves'
}

# #78: where the labelled test set lives, and why never under docs/ (ADR-0005 sends docs/ to the model).
test_adr_0005_test_set_location() {
  has test_adr_0005_test_set_location architectural-decision-records/ADR-0005.md \
    '^- \*\*Test set:\*\* .*`\.github/ai-review/test-set/`.*never under `docs/`' \
    '^- \*\*#79:\*\* .*runs the labelled test set through `\.github/ai-review/score\.sh`'
}

test_78_exception_recorded() {
  has test_78_exception_recorded docs/runtime-truth/telemetry-standard.md \
    '^\| 2026-12-04 \| \[#78\].*\| CI only, not product runtime.*job summary.*#80.*\| Product Owner, 2026-12-03'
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
test_cited_commits_on_main
test_non_citations_have_reasons
test_57_done_exception_recorded
test_adr_0004
test_ci_duration_recorded
test_security_policy
test_security_triage_rules
test_readme_knowledge_only_in_repo
test_adr_0005_decision
test_adr_0005_shadow_mode
test_adr_0005_off_switch
test_adr_0005_data_boundary
test_adr_0005_key_protection
test_adr_0005_refusals
test_adr_0005_linked
test_c4_records_claude_api
test_77_exception_recorded
test_adr_0005_test_set_location
test_78_exception_recorded
echo
if [ "$fails" -eq 0 ]; then echo "PASS: all tests"; else echo "FAIL: $fails test(s)"; fi
exit $((fails > 0))

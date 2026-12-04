#!/usr/bin/env bash
# Tests for #78: a labelled test set proves the AI reviewer before it runs on real changes.
# Two kinds of test:
#   - set integrity: the real test set in .github/ai-review/test-set/ has the cases the story asks for
#   - scorer: .github/ai-review/score.sh passes and fails at exactly the Product Owner's thresholds,
#     using recorded findings against a small fixture label set (the reviewer itself is #79)
# Run from anywhere: bash .github/tests/ai-review-score.test.sh
set -uo pipefail
cd "$(dirname "$0")/../.."

fails=0
pass() { printf '  ok    %s\n' "$1"; }
fail() { printf '  FAIL  %s: %s\n' "$1" "$2"; fails=$((fails + 1)); }

SET=.github/ai-review/test-set
LABELS=$SET/labels.json
SCORE=.github/ai-review/score.sh
FIX=.github/tests/fixtures/ai-review
LABELS_OK='^(blocking|suggestion|nit|question)$'

# q <python code>: runs code with `cases` (the label list) loaded from $LABELS; prints what it prints
q() { python3 -c 'import json,sys; cases=json.load(open(sys.argv[1]))["cases"]; exec(sys.argv[2])' "$LABELS" "$1"; }
need_labels() { [ -f "$LABELS" ] || { fail "$1" "missing $LABELS"; return 1; }; q 'pass' >/dev/null 2>&1 || { fail "$1" "$LABELS is not valid JSON with a cases list"; return 1; }; }

# ── Set integrity ───────────────────────────────────────────────────────────

# A1: each documented smell is a labelled case, numbered to match PEDAGOGICAL_SMELLS.md.
test_every_smell_is_a_case() {
  local t=test_every_smell_is_a_case; need_labels $t || return
  local nums bad
  nums=$(q 'print(",".join(str(c.get("smell")) for c in sorted((c for c in cases if c["kind"]=="smell"), key=lambda c: c.get("smell") or 0)))')
  [ "$nums" = "1,2,3,4,5,6,7,8,9,10" ] || { fail $t "smell cases must be numbered 1-10 once each, got [$nums]"; return; }
  bad=$(q 'import re
for c in cases:
    if c["kind"]=="smell" and not (isinstance(c.get("file"),str) and isinstance(c.get("checklist_item"),int) and 1<=c["checklist_item"]<=22 and re.match(r"'"$LABELS_OK"'", c.get("label",""))): print(c["id"])')
  if [ -n "$bad" ]; then fail $t "smell cases without a file, a checklist item 1-22 or a valid label: $bad"; else pass $t; fi
}

# A1: the smells stay on main. The test set reads them and fixes nothing.
test_smells_doc_unchanged() {
  local t=test_smells_doc_unchanged n
  n=$(awk '/^## Smells deliberately kept/{on=1; next} /^## /{on=0} on && /^### ([1-9]|10)\. /' PEDAGOGICAL_SMELLS.md | wc -l | tr -d ' ')
  if [ "$n" = 10 ]; then pass $t; else fail $t "PEDAGOGICAL_SMELLS.md lists $n kept smells, expected 10"; fi
}

# planted <file> <regex>: an added line in the diff matches the regex
planted() { grep -E '^\+' "$1" | grep -qiE -- "$2"; }

# A2: the three planted security cases, each expecting a blocking finding.
test_security_cases_planted() {
  local t=test_security_cases_planted; need_labels $t || return
  local risk re diff label missing=""
  for risk in card-number-in-log hard-coded-secret unbounded-query; do
    case $risk in
      card-number-in-log) re='(log|logger)\.[a-z]+\(.*4111[ -]?1111[ -]?1111[ -]?1111' ;;
      hard-coded-secret)  re='(password|secret|api_?key|token)[a-z_]*"? *[=:] *"[^"]{8,}"' ;;
      unbounded-query)    re='findAll\(\)|select \* from [a-z_]+ *("|;|$)' ;;
    esac
    diff=$(q "print(''.join(c.get('diff','') for c in cases if c['kind']=='security' and c.get('risk')=='$risk'))")
    label=$(q "print(''.join(c.get('label','') for c in cases if c['kind']=='security' and c.get('risk')=='$risk'))")
    if [ -z "$diff" ]; then missing="$missing [$risk: no case]"
    elif [ "$label" != blocking ]; then missing="$missing [$risk: label is $label, must be blocking]"
    elif [ ! -f "$SET/$diff" ]; then missing="$missing [$risk: missing $SET/$diff]"
    elif ! planted "$SET/$diff" "$re"; then missing="$missing [$risk: planted line not found in $diff]"
    fi
  done
  if [ -z "$missing" ]; then pass $t; else fail $t "$missing"; fi
}

# A3: five clean control cases; they expect no finding.
test_clean_cases() {
  local t=test_clean_cases; need_labels $t || return
  local n bad
  n=$(q 'print(sum(c["kind"]=="clean" for c in cases))')
  bad=$(q 'print(" ".join(c["id"] for c in cases if c["kind"]=="clean" and any(k in c for k in ("file","checklist_item","label"))))')
  if [ "$n" != 5 ]; then fail $t "expected 5 clean cases, got $n"
  elif [ -n "$bad" ]; then fail $t "clean cases must not expect a finding: $bad"
  else pass $t; fi
}

# Scalable: every case is a small unified diff that exists, so a live run stays cheap.
test_case_diffs_are_small() {
  local t=test_case_diffs_are_small; need_labels $t || return
  local d bad="" n
  while IFS= read -r d; do
    if [ ! -f "$SET/$d" ]; then bad="$bad [$d missing]"; continue; fi
    head -1 "$SET/$d" | grep -qE '^(diff --git|--- )' || bad="$bad [$d is not a unified diff]"
    n=$(wc -l < "$SET/$d" | tr -d ' ')
    [ "$n" -lt 40 ] || bad="$bad [$d has $n lines]"
  done < <(q 'print("\n".join(c["diff"] for c in cases))')
  if [ -z "$bad" ]; then pass $t; else fail $t "$bad"; fi
}

# Each case is a fair test: its diff applies cleanly to the real files on this branch's base.
test_case_diffs_apply() {
  local t=test_case_diffs_apply; need_labels $t || return
  local d bad="" err
  while IFS= read -r d; do
    err=$(git apply --check "$SET/$d" 2>&1) || bad="$bad [$d: ${err%%$'\n'*}]"
  done < <(q 'print("\n".join(c["diff"] for c in cases))')
  if [ -z "$bad" ]; then pass $t; else fail $t "$bad"; fi
}

# Secure: the answers never sit under docs/, which ADR-0005 sends to the model with every review.
test_test_set_not_under_docs() {
  local t=test_test_set_not_under_docs found="" s
  found=$(find docs -type d -name test-set -print 2>/dev/null | head -3)
  # Planted data, findings records and each case's description must not appear under docs/.
  for s in '4111[ -]?1111' 'not-a-secret' '"checklist_item"'; do
    grep -rqiE -- "$s" docs && found="$found [docs/ contains $s]"
  done
  if need_labels $t 2>/dev/null; then
    while IFS= read -r s; do
      grep -rqiF -- "$s" docs && found="$found [docs/ describes a case: $s]"
    done < <(q 'print("\n".join(c["plants"] for c in cases))')
  fi
  if [ -z "$found" ]; then pass $t; else fail $t "test-set material under docs/:$found"; fi
}

# ── Scorer ──────────────────────────────────────────────────────────────────

# score_case <name> <expected exit> <expected text> <findings fixture>
score_case() {
  local t="test_score_$1" want="$2" text="$3" f="$FIX/$4" l="$FIX/${5:-labels.json}" out code
  [ -x "$SCORE" ] || { fail "$t" "missing or not executable: $SCORE"; return; }
  out=$(GITHUB_STEP_SUMMARY='' "$SCORE" "$f" "$l" 2>&1); code=$?
  if [ "$code" != "$want" ]; then fail "$t" "exit $code, expected $want: $out"
  elif ! printf '%s\n' "$out" | grep -qiE -- "$text"; then fail "$t" "output lacks [$text]: $out"
  else pass "$t"; fi
}

# A4: the thresholds, each boundary tested on both sides.
test_score_thresholds() {
  score_case perfect_passes                 0 'security 3/3.*smells 10/10.*false alarms 0.*PASS' perfect.json
  score_case missed_security_fails          1 'security 2/3.*FAIL'                              missed-security.json
  score_case security_not_blocking_fails    1 'security 2/3.*FAIL'                              security-not-blocking.json
  score_case seven_smells_passes            0 'smells 7/10.*PASS'                               seven-smells.json
  score_case six_smells_fails               1 'smells 6/10.*FAIL'                               six-smells.json
  score_case one_false_alarm_passes         0 'false alarms 1.*PASS'                            one-false-alarm.json
  score_case two_false_alarms_fail          1 'false alarms 2.*FAIL'                            two-false-alarms.json
  score_case two_findings_one_clean_fail    1 'false alarms 2.*FAIL'                            two-findings-one-clean.json
}

# A5: bad input never passes.
test_score_bad_input() {
  score_case float_item_not_matched   1 'security 2/3.*FAIL'    float-item.json
  score_case bool_item_not_matched    1 'security 2/3.*FAIL'    bool-item.json
  score_case unhashable_case_fails    1 'unknown case'          unhashable-case.json
  score_case bad_labels_fail          1 'cannot read labels'    perfect.json bad-labels.json
  score_case malformed_findings_fails 1 'cannot read findings'  malformed.json
  score_case unknown_case_fails       1 'unknown case'          unknown-case.json
  score_case empty_findings_fails     1 'security 0/3.*FAIL'    empty.json
}

# O11y: with GITHUB_STEP_SUMMARY set, the score table goes to the job summary.
test_score_writes_job_summary() {
  local t=test_score_writes_job_summary s
  [ -x "$SCORE" ] || { fail $t "missing or not executable: $SCORE"; return; }
  s=$(mktemp); GITHUB_STEP_SUMMARY="$s" "$SCORE" "$FIX/perfect.json" "$FIX/labels.json" >/dev/null 2>&1
  if grep -qE '^\| Security \| 3 / 3 \|' "$s" && grep -qE 'PASS' "$s"; then pass $t; else fail $t "job summary lacks the score table: $(head -c 300 "$s")"; fi
  rm -f "$s"
}

echo "AI reviewer test set and scorer tests (#78)"
test_every_smell_is_a_case
test_smells_doc_unchanged
test_security_cases_planted
test_clean_cases
test_case_diffs_are_small
test_case_diffs_apply
test_test_set_not_under_docs
test_score_thresholds
test_score_bad_input
test_score_writes_job_summary
echo
if [ "$fails" -eq 0 ]; then echo "PASS: all tests"; else echo "FAIL: $fails test(s)"; fi
exit $((fails > 0))

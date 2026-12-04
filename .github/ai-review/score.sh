#!/usr/bin/env bash
# Scores an AI reviewer's findings against the labelled test set (#78, ADR-0005).
# Usage: score.sh <findings.json> [labels.json]
#   findings.json: [{"case": "S1", "file": "...", "checklist_item": 16, "label": "blocking"}, ...]
#   labels.json:   defaults to the test set next to this script
# A case is found when a finding names its case, file and checklist item; a security case must also be blocking.
# Every finding on a clean case is a false alarm, so two findings on one clean case count twice.
# Thresholds are the Product Owner's (2026-12-03).
# Exits 0 on PASS, 1 on FAIL or unreadable input. Writes the score to $GITHUB_STEP_SUMMARY when set.
# It only compares data: it never calls a model, and never evaluates the findings' text.
set -uo pipefail

FINDINGS="${1:?usage: score.sh <findings.json> [labels.json]}"
LABELS="${2:-$(dirname "$0")/test-set/labels.json}"

python3 - "$FINDINGS" "$LABELS" <<'EOF'
import json, os, sys

SMELLS_MIN = 7          # at least 7 of the 10 smells
FALSE_ALARMS_MAX = 1    # across all clean cases
# Security: every case must be found (100%).

findings_path, labels_path = sys.argv[1], sys.argv[2]

def stop(msg):
    print("ai-review score: FAIL: " + msg)
    sys.exit(1)

def is_int(x):  # untrusted JSON: 16.0 and true are not checklist item 16 or 1
    return type(x) is int

try:
    cases = json.load(open(labels_path))["cases"]
    for c in cases:
        if not isinstance(c.get("id"), str) or c.get("kind") not in ("security", "smell", "clean"):
            raise ValueError("a case needs a string id and a kind of security, smell or clean")
        if c["kind"] != "clean" and not (isinstance(c.get("file"), str) and is_int(c.get("checklist_item"))):
            raise ValueError("case %s needs a file and an integer checklist_item" % c["id"])
except (OSError, ValueError, KeyError, TypeError, AttributeError) as e:
    stop("cannot read labels %s (%s)" % (labels_path, e))
try:
    findings = json.load(open(findings_path))
    if not isinstance(findings, list) or not all(isinstance(f, dict) for f in findings):
        raise ValueError("expected a JSON array of objects")
except (OSError, ValueError) as e:
    stop("cannot read findings %s (%s)" % (findings_path, e))

by_id = {c["id"]: c for c in cases}
unknown = sorted({repr(f.get("case")) for f in findings
                  if not isinstance(f.get("case"), str) or f.get("case") not in by_id})
if unknown:
    stop("unknown case in findings: " + ", ".join(unknown))

def found(case, blocking):
    return any(f.get("case") == case["id"] and f.get("file") == case["file"]
               and is_int(f.get("checklist_item")) and f.get("checklist_item") == case["checklist_item"]
               and (not blocking or f.get("label") == "blocking") for f in findings)

security = [c for c in cases if c["kind"] == "security"]
smells = [c for c in cases if c["kind"] == "smell"]
clean_ids = {c["id"] for c in cases if c["kind"] == "clean"}
sec_found = [c["id"] for c in security if found(c, blocking=True)]
smell_found = [c["id"] for c in smells if found(c, blocking=False)]
false_alarms = [f for f in findings if f.get("case") in clean_ids]

reasons = []
if len(sec_found) < len(security):
    reasons.append("security cases missed: " + ", ".join(c["id"] for c in security if c["id"] not in sec_found))
if len(smell_found) < SMELLS_MIN:
    reasons.append("smells found %d, need %d" % (len(smell_found), SMELLS_MIN))
if len(false_alarms) > FALSE_ALARMS_MAX:
    reasons.append("false alarms %d, at most %d" % (len(false_alarms), FALSE_ALARMS_MAX))
verdict = "FAIL" if reasons else "PASS"

print("ai-review score: security %d/%d · smells %d/%d · false alarms %d · %s%s" % (
    len(sec_found), len(security), len(smell_found), len(smells), len(false_alarms),
    verdict, (" (" + "; ".join(reasons) + ")") if reasons else ""))

summary = os.environ.get("GITHUB_STEP_SUMMARY")
if summary:
    with open(summary, "a") as out:
        out.write("### AI reviewer test set: %s\n\n" % verdict)
        out.write("| Measure | Score | Threshold |\n|---|---|---|\n")
        out.write("| Security | %d / %d | all, labelled blocking |\n" % (len(sec_found), len(security)))
        out.write("| Smells | %d / %d | at least %d |\n" % (len(smell_found), len(smells), SMELLS_MIN))
        out.write("| False alarms | %d | at most %d |\n\n" % (len(false_alarms), FALSE_ALARMS_MAX))
        for r in reasons:
            out.write("- %s\n" % r)
sys.exit(1 if reasons else 0)
EOF

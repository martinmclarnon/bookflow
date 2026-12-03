#!/usr/bin/env bash
# Turn CI job results into one pass/fail: the ci-passed check (#17).
# Reads the jobs' results from $NEEDS, the JSON of ${{ toJSON(needs) }}.
# Passes only if every job succeeded or was skipped (path filters skip jobs a change doesn't need).
# Fails, naming the job, if any job failed or was cancelled, or if there are no results at all.
# A matrix job reports one result: which leg failed is shown in that leg's own check on the PR.
set -uo pipefail

python3 - <<'EOF'
import json, os, sys
try:
    needs = json.loads(os.environ.get("NEEDS", ""))
    results = {job: info["result"] for job, info in needs.items()}
except (ValueError, TypeError, KeyError, AttributeError) as e:
    print("ci-passed: cannot read job results from NEEDS (%s)" % e)
    sys.exit(1)
if not results:
    print("ci-passed: no job results; nothing was proven")
    sys.exit(1)
bad = False
for job, result in sorted(results.items()):
    if result == "success":
        continue
    if result == "skipped":
        print("skipped: %s (not needed by this change)" % job)
    else:
        print("%s: %s" % ({"failure": "failed"}.get(result, result), job))
        bad = True
if bad:
    print("ci-passed: FAILED. See the named job's check on the pull request.")
    sys.exit(1)
print("ci-passed: all jobs passed (%d)" % len(results))
EOF

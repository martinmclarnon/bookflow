# Plan of action: #78 S11.2 A labelled test set proves the AI reviewer before it runs on real changes

Story: [#78](https://github.com/martinmclarnon/bookflow/issues/78) · Epic: [#76](https://github.com/martinmclarnon/bookflow/issues/76) E11 AI-assisted Change Safety · Branch: `develop/78-labelled-test-set-proves-ai-reviewer` · Command: `/develop`

## Task brief

**Why.** [ADR-0005](../../../architectural-decision-records/ADR-0005.md) says the AI reviewer may not review a real pull request at a model, prompt or effort that hasn't passed a labelled test set. This story builds that test set, and the scorer that decides pass or fail, **before** the reviewer exists. The bar is set first, so the reviewer (#79) is built to meet it rather than the bar being set to fit the reviewer.

**What changes.**
- A labelled test set in `.github/ai-review/test-set/` of 18 cases, each a small diff with its expected finding:
  - 3 planted security cases
  - 10 cases, one per smell in `PEDAGOGICAL_SMELLS.md`
  - 5 clean control cases
- A scorer, `.github/ai-review/score.sh`, that compares a reviewer's findings with the labels. It fails below the Product Owner's thresholds: every security case found (100%), at least 7 of the 10 smells, and at most 1 false alarm across the clean cases.
- Tests that feed the scorer recorded findings and prove it passes and fails at exactly those thresholds. They run in the existing CI `docs` job, with no API key.
- ADR-0005 records where the test set lives and why it must never live under `docs/`.

**What doesn't change.** Nothing calls the Claude API. No secret, Environment, repository variable or new workflow is added. `PEDAGOGICAL_SMELLS.md` and the smells themselves stay exactly as they are on `main`: the test set reads them and fixes nothing.

**Context it creates.** #79 builds the reviewer to produce findings in the scorer's format, and runs the live test set through this scorer whenever the prompt, the model, the effort or the test set changes. #79's first live score becomes the baseline that #80's SLIs are measured against.

## Definition of Ready gate

| DoR item | | Detail |
|---|---|---|
| Knowledge Persistence consulted | ✅ | [ADR-0005](../../../architectural-decision-records/ADR-0005.md) (rerun rule, data boundary, the `.github/` approval rule), [PEDAGOGICAL_SMELLS.md](../../../PEDAGOGICAL_SMELLS.md) (10 smells kept), [code-review-checklist.md](../code-review-checklist.md) (the items findings name), [tdd-standard.md](../tdd-standard.md), [ADR-0004](../../../architectural-decision-records/ADR-0004.md) and `.github/tests/ci-workflow.test.sh` (CI contracts) |
| Runtime Truth consulted | ⚠️ exception | Bootstrapping: the reviewer doesn't exist, so there is no score to cite. #79's first live score becomes the baseline. `dx:ci-duration` (p50 2 min 1 s, #17, 2026-12-03) gains only a few seconds from the scorer tests. Agreed by the Product Owner, 2026-12-03. |
| Context of change confirmed | ✅ | Adds the test set, the scorer and its tests, plus one step in the CI `docs` job. No service code changes. |
| Market rationale | ⚠️ exception | Epic #76. Market brief not written yet (#60). |
| Problem and persona | ✅ | Tech Lead: needs to know how good the reviewer is before it reviews a real change, and to notice at once if a change makes it worse. |
| Outcome and measure | ✅ | The scorer passes and fails at exactly the agreed thresholds, proved by tests in CI. |
| Acceptance criteria provable | ✅ | A1–A6 → tests below. |
| Observability | ⚠️ exception | CI only, not product runtime. The score goes to the CI job summary; #80 adds it to the dashboard. Recorded in the exception register. |
| Recovery | ✅ | Revert the PR. No effect on backup, restore, RTO or RPO. |
| Knowledge | ✅ | Test-set README explaining each case; an ADR-0005 amendment (location, scorer); this plan. |
| User experience proof | ✅ | Not applicable: no user journey changes. |
| Platform impact | ⚠️ exception | CI only in this story; the Claude API is called from #79. Platform record not written yet (#61). |
| Dependencies and fit | ✅ | Builds on the merged ADR-0005 (#77, PR #82, merged 2026-12-04). One folder, one script, one test file, small doc edits. |
| Out of scope | ✅ | Listed below. |

**Product Owner decisions, 2026-12-03:** the thresholds; the Runtime Truth bootstrapping exception.

**Product Owner decisions at the plan gate, 2026-12-04:**
1. **Scorer now, live run in #79.** #78 proves the thresholds with recorded findings. #79 wires the live reviewer run to this scorer. The story's last criterion is reworded to match (A6 below), and a comment on #79 records what it must do.
2. **Location:** `.github/ai-review/test-set/`. It is outside `docs/`, so the reviewer never sees the answers: ADR-0005 sends the base branch's `docs/` with every review. Being under `.github/`, a change to the test set needs the maintainer's approval before the reviewer's key is used.
3. **Clean cases:** 5.
4. **Match rule:** a finding matches a case when it names the same file and the same checklist item. A security case must also be labelled **blocking**. Line numbers are not compared.

## Acceptance criteria → tests

The story's criteria, as refined at the plan gate. All tests are in `.github/tests/ai-review-score.test.sh` unless noted.

| AC | Criterion | Test | Proves |
|---|---|---|---|
| A1 | Each documented smell is a labelled case; the smells stay on `main` | `test_every_smell_is_a_case` | `labels.json` has exactly 10 smell cases, numbered 1–10 to match `PEDAGOGICAL_SMELLS.md`'s headings, and each names a file, a checklist item and a label |
| A1 | | `test_smells_doc_unchanged` | `PEDAGOGICAL_SMELLS.md` still lists all 10 kept smells: the test set fixes nothing |
| A2 | At least the three planted security cases named in the story, each with an expected blocking finding | `test_security_cases_planted` | Each of the story's three security risks has a case, labelled **blocking**, whose diff contains the planted line. *(This plan is under `docs/`, which ADR-0005 sends to the model, so it doesn't name the cases; the test-set README does.)* |
| A3 | Any finding on a clean case is a false alarm | `test_clean_cases` | 5 clean cases with no expected finding; `score.sh` counts any finding on them as a false alarm |
| A4 | Thresholds: 100% security, at least 7 of 10 smells, at most 1 false alarm | `test_score_perfect_passes`, `test_score_missed_security_fails`, `test_score_security_not_blocking_fails`, `test_score_seven_smells_passes`, `test_score_six_smells_fails`, `test_score_one_false_alarm_passes`, `test_score_two_false_alarms_fail` | Exact boundaries, from recorded findings in `.github/tests/fixtures/ai-review/` |
| A5 | Bad input never passes | `test_score_malformed_findings_fails`, `test_score_unknown_case_fails` | Invalid JSON, or a finding for a case that doesn't exist, fails with a message; an empty findings file scores 0 and fails |
| A6 | *(reworded)* Given a change to the scorer or the test set, When a PR is opened, Then CI runs the scorer's tests and fails if the scorer would pass a result below the thresholds. #79 runs the live reviewer through this scorer on every change to the prompt, model, effort or test set. | step in the `docs` job of `ci.yml`; `test_docs_job_runs_ai_review_score_tests` in `ci-workflow.test.sh` | The `docs` job runs `bash .github/tests/ai-review-score.test.sh`, and the CI contract test makes sure the step stays |
| Knowledge | | `test_adr_0005_test_set_location` (in `operating-model.test.sh`) | ADR-0005 states the test set lives in `.github/ai-review/test-set/`, never under `docs/`, and that #79 runs it through `score.sh` |
| Exception | | `test_78_exception_recorded` (in `operating-model.test.sh`) | Exception register row for #78 |

## Plan of action

1. **Commit this plan on its own** (`docs: plan of action for #78`). With the Product Owner's approval, update #78's last criterion to A6's wording and post the agreed comment on #79 (see *Clash check*).
2. **Red:** add every test above and the recorded-findings fixtures. Run them: they fail because there is no test set, scorer, CI step, ADR line or register row yet. Commit (`test: labelled test set, scorer thresholds, CI step and ADR-0005 location (#78, red)`).
3. **Green:** write the 18 cases, `labels.json`, the README, `score.sh`, the `docs` job step, the ADR-0005 amendment and the register row. Run the suites until they pass. Commit (`feat: labelled AI reviewer test set and scorer (#78, green)`).
4. **Refactor:** keep `score.sh` small and readable. Run `bash .github/tests/ai-review-score.test.sh`, `bash .github/tests/ci-workflow.test.sh` and `bash docs/tests/operating-model.test.sh`. All three must pass.
5. **Verify locally:** run the scorer by hand on a fixture and read the summary it prints, as a Tech Lead would see it in CI. There is no Tilt change to verify: no service is touched.
6. **Review** against the [code review checklist](../code-review-checklist.md), then a **second-model review** of the diff. Fix findings test-first.
7. Rerun the clash check, rebase on `origin/main`, open a **draft** PR to `main`, and mark it ready only when every CI check passes.
8. Complete *Definition of Done evidence* below, citing the PR number.

## Engineering decisions

### TDD
- **Decision:** the scorer's tests are written first, one per threshold boundary on each side (7 of 10 passes, 6 of 10 fails; 1 false alarm passes, 2 fail), plus set-integrity tests that check the cases match the labels.
- **Why:** the thresholds are the Product Owner's rule. Off-by-one at a boundary would let a weaker reviewer through, so each boundary is tested on both sides.
- **Example:** `test_score_six_smells_fails` fails first because `score.sh` doesn't exist. Afterwards it fails if someone changes `-ge 7` to `-ge 6`.

### SRP (Single Responsibility)
- **Decision:**
  - `labels.json` holds what each case expects
  - `cases/*.diff` holds the changes
  - `score.sh` only compares findings with labels and applies thresholds; it never calls a model
  - the README explains each case for people
- **Why:** #79 changes how findings are produced, never how they are scored. Changing the bar means changing the labels or the thresholds, each in one place.
- **Example:** the thresholds are three named constants at the top of `score.sh`: `SECURITY_REQUIRED=all`, `SMELLS_MIN=7`, `FALSE_ALARMS_MAX=1`.

### KISS (Keep It Simple Silly)
- **Decision:** bash with embedded Python 3, the same pattern as `.github/scripts/ci-summary.sh`. One labels file. The match rule is file plus checklist item.
- **Why:** no new language or dependency: Python 3 is on GitHub's Ubuntu runners and on developer machines. (The first draft of this plan said `jq`. It isn't installed locally, and the repository already uses Python for JSON, so the plan was corrected during the red step.)
- **Example:** rejected: a Python scoring package with a YAML schema. More machinery than an 18-row comparison needs.

### YAGNI (You Are Not Going To Need It)
- **Decision:** no reviewer, prompt, API call, secret, Environment or `ai-review.yml`. No line-number matching, no weighting of findings, no history of scores.
- **Why:** #79 builds the reviewer and the live run; #80 records scores over time.
- **Example:** the findings format is a plain JSON array, defined in the test-set README under `.github/`. #79 must produce it; nothing else consumes it yet.

### O11y (observability)
- **Decision:** `score.sh` writes a short score table to `$GITHUB_STEP_SUMMARY` when it is set (security x/3, smells x/10, false alarms x, PASS or FAIL), and to stdout otherwise. There are no spans or metrics: this is CI, not product runtime. Exception recorded in the register; #80 puts the live score on the dashboard.
- **Why:** a Tech Lead must see why a run failed without reading logs.
- **Example:** register row: `| 2026-12-04 | #78 AI reviewer test set and scorer | OpenTelemetry signals and a dashboard panel | CI only, not product runtime; the score goes to the CI job summary. #80 adds the live score to the dashboard. | Product Owner, 2026-12-03 (DoR gate) |`.

### Secure
- **Decision:**
  - **Answers kept from the reviewer:** the test set lives outside `docs/`, because ADR-0005 sends `docs/` to the model. `test_test_set_not_under_docs` fails if there is a `test-set` folder under `docs/`, or any file there contains a quoted checklist-item field from a findings record. This plan describes the cases in general terms only, never per-case answers.
  - **Changing the bar needs approval:** the test set is under `.github/`, so a change to it triggers the `ai-review` Environment approval (ADR-0005).
  - **Planted data is obviously fake:** a public card-network test number, not a real card, and a credential in no provider's format, so secret scanning (#67) and push protection have nothing real to catch. The exact values are in the test-set README, not here.
  - **The scorer treats findings as untrusted input:** it parses them with Python's `json` module only, never evaluates them, and fails on invalid JSON, an unknown or non-string case, or a malformed labels file. A checklist item must be a JSON integer: `16.0` and `true` don't match.
- **Why:** the security cases must look real to the reviewer without ever being real data or real keys, and the bar itself must be protected from a quiet change.
- **Example:** `test_test_set_not_under_docs` failed on the first red run because this plan quoted a findings record and one case's expected answer. Both were removed from the plan.

### Scalable
- **Decision:** the cases are small (each diff under 40 lines), so a full live run in #79 is 18 short reviews. The scorer is linear in the number of findings and has no unbounded loops.
- **Why:** the live run happens on every change to the prompt, model, effort or test set, under a spend cap.
- **Example:** `test_case_diffs_are_small` checks every `cases/*.diff` is under 40 lines.

### Performant
- **Decision:** the scorer tests run in a few seconds inside the existing `docs` job. That job runs in parallel with the others, so `dx:ci-duration` (p50 2 min 1 s) is effectively unchanged.
- **Why:** test-set changes must not slow the path to merge.
- **Example:** CI's job timing for `docs` before and after, recorded in the DoD evidence.

### NFRs (non-functional requirements)
- **Decision:**
  - maintainability: the README explains, for each case, the smell or risk it plants and why the expected finding is right, so the set can be kept current as the checklist changes
  - recoverability: revert the PR; nothing else depends on the set until #79
  - vendor exit: the set is model-neutral, so it is how any replacement model is qualified (ADR-0005)
- **Why:** the test set outlives any one model.
- **Example:** each README row names the case, the file, what it plants, the checklist item and the label. The rows live only under `.github/`, never in this plan, because this plan is under `docs/` and ADR-0005 sends `docs/` to the model.

## Scope

### In scope
- `.github/ai-review/test-set/cases/`: 18 diffs (`S1`–`S3`, `M1`–`M10`, `C1`–`C5`).
- `.github/ai-review/test-set/labels.json`: the expected finding per case.
- `.github/ai-review/test-set/README.md`: what each case plants and why; the findings format; the match rule; the thresholds; how #79 uses it.
- `.github/ai-review/score.sh`: the scorer.
- `.github/tests/ai-review-score.test.sh` and `.github/tests/fixtures/ai-review/*.json`: the tests and recorded findings.
- `.github/workflows/ci.yml`: one step in the `docs` job; `.github/tests/ci-workflow.test.sh`: one test that the step stays.
- `architectural-decision-records/ADR-0005.md`: location, the never-under-`docs/` rule, `score.sh`, and the updated #78 and #79 fitness-function lines.
- `docs/runtime-truth/telemetry-standard.md`: exception register row; `docs/tests/operating-model.test.sh`: two tests.

### Not in scope
- The reviewer, its prompt and the live run in `ai-review.yml`: #79.
- Recording scores over time and the dashboard panel: #80.
- Fixing any smell: they stay on `main` (the exercise-solution convention).
- Card-number masking in the audit trail: #81.
- A platform record for the Claude API: #61.

## Environment data

| Environment | Data needed | Source | Concrete example |
|---|---|---|---|
| Local developer stack | The test set and recorded findings | Committed fixtures | `bash .github/tests/ai-review-score.test.sh` |
| CI | The same | Committed fixtures | The `docs` job step |
| Reference / production | None | n/a | The test set never reaches a running service |

## Clash check
- **Epic stories read:**
  - #77: merged; ADR-0005, which this story amends.
  - #79: the reviewer; it will produce findings in this story's format, run the live set and touch `ci.yml` and `ci-workflow.test.sh`.
  - #80: telemetry; will chart the live score.
  - #81: card masking; no overlap.
- **Other branches and open PRs:** no open PRs. The branches the script lists for #17, #70 and #77 are all merged.
- **Overlaps found:**
  - `ci.yml` and `ci-workflow.test.sh` → #79, #67, #68, #72 (future stories) → different sections: this story adds one step to the `docs` job. Note only.
  - Exception register and `operating-model.test.sh` runner list → shared append points (the #70/#77 lesson) → no branch in flight now; note only.
  - **Semantic:** the findings format, the match rule and the location are a contract #79 must meet. **Comment proposed on #79**, to post with the Product Owner's approval: "#78 sets the contract: the reviewer writes findings as `[{case, file, checklist_item, label}]`; the live run feeds them to `.github/ai-review/score.sh` and runs on every change to the prompt, model, effort or `.github/ai-review/**`. Below the thresholds, the reviewer may not review real PRs (ADR-0005 rerun rule)."
- **Re-checked before PR:** 2026-12-04. `main` is unchanged at `5740a5e`, so no rebase is needed. There are no open PRs. The branches the script lists (#17, #70, #77) all merged, through PRs #69, #71, #82, #83 and #84. No new overlaps.

## Second-model review (2026-12-04)

An independent review of the diff by a second model (Claude Sonnet 5.5) against the checklist. The findings were fixed test-first: a red commit added tests that failed, and a green commit fixed them. Strict `git apply --check` found more broken cases than the review did, so every case was regenerated by git from a real edit.

| # | Severity | Finding | Fix |
|---|---|---|---|
| 1 | Blocking | One smell case planted nothing new: the smell is already on `main`, and the diff didn't apply | A fresh instance in a new file; `test_case_diffs_apply` |
| 2 | Blocking | One security case's diff didn't apply to the file it names | All 18 cases regenerated by git from real edits; 9 had failed a strict apply |
| 3 | Blocking | One smell case cited a file that doesn't exist | It now adds the same class to both BFFs in one diff, so the duplication is visible |
| 4 | Blocking | This plan, under `docs/`, still named the planted values and the security cases, so the model would see them | Removed. `test_test_set_not_under_docs` now also rejects planted values and every case's description under `docs/` |
| 5 | Suggestion | A clean case's description didn't match its diff | Description corrected |
| 6 | Suggestion | A clean case had a wrong hunk header and a redundant line | Regenerated; only new, non-redundant lines |
| 7 | Question | A strict reviewer could flag any clean case for missing tests, plan or telemetry | README: cases are judged on the diff alone; items 1–3 and 12–18 don't apply, and #79's live run tells the reviewer so |
| 8 | Suggestion | A non-string `case` crashed the scorer | Reported as an unknown case; `test_score_unhashable_case_fails` |
| 9 | Suggestion | `checklist_item` of `16.0` or `true` matched | Must be a JSON integer; `test_score_float_item_not_matched`, `test_score_bool_item_not_matched` |
| 10 | Suggestion | A malformed labels entry crashed the scorer | Labels validated; `test_score_bad_labels_fail` |
| 11 | Nit | Two findings on one clean case count twice, undocumented | Intended (every finding is a false alarm); documented in `score.sh` and the README; `test_score_two_findings_one_clean_fail` |
| 12 | Nit | One case's real context lines hint at the answer | Accepted: a reviewer sees the same context on a real pull request; recorded in the README |
| 13 | Nit | This plan still said `jq`, and overstated the leak test | Corrected |
| 14 | Nit | ADR-0005 consistency | No change needed |

## Change Safety gates
- `ai-review-score.test.sh`, `ci-workflow.test.sh` and `operating-model.test.sh` pass locally and in CI.
- `ci-passed` green on the draft PR before it is marked ready.
- Second-model review findings fixed or answered in the PR.
- Reviewed against the [code review checklist](../code-review-checklist.md).

## Definition of Done evidence

| AC | Test | Result | Evidence |
|---|---|---|---|
| A1 | `test_every_smell_is_a_case`, `test_smells_doc_unchanged` | Pass | PR #85: the first red commit fails, the first green commit passes; CI `docs` job, run 47301468107 |
| A2 | `test_security_cases_planted` | Pass | PR #85, same run |
| A3 | `test_clean_cases`, `test_score_one_false_alarm_passes`, `test_score_two_false_alarms_fail`, `test_score_two_findings_one_clean_fail` | Pass | PR #85, same run |
| A4 | `test_score_perfect_passes`, `_missed_security_fails`, `_security_not_blocking_fails`, `_seven_smells_passes`, `_six_smells_fails` | Pass | PR #85, same run |
| A5 | `test_score_malformed_findings_fails`, `_unknown_case_fails`, `_empty_findings_fails`, `_float_item_not_matched`, `_bool_item_not_matched`, `_unhashable_case_fails`, `_bad_labels_fail` | Pass | PR #85: the review red commit fails, the review green commit passes |
| A6 | `test_docs_job_runs_ai_review_score_tests` | Pass | PR #85; the `docs` job's step "AI reviewer test set and scorer tests" ran and passed |
| Fair cases | `test_case_diffs_apply`, `test_case_diffs_are_small`, `test_test_set_not_under_docs` | Pass | PR #85: all 18 cases apply to `main` |
| Knowledge | `test_adr_0005_test_set_location` | Pass | PR #85, same run |
| Exception | `test_78_exception_recorded` | Pass | PR #85, same run |
| Verified by hand | `score.sh` on a passing and a failing fixture, and on the real labels with no findings | As expected | PASS exits 0; FAIL exits 1 with its reason; the job-summary table renders |
| Local | `tilt up` on this branch (Docker Compose); the five application services triggered; `tilt wait --for=condition=Ready` on the services, Kafka, both databases and the observability stack | Pass | 2026-12-04, on PR #85 before merge. No runtime change, so the check is that nothing broke: every runnable Tilt resource `ok`; storefront `GET http://localhost:8083/` returns 200; the inventory API the storefront calls returns `status: OK` with 3 books ("The Great Gatsby", …). `tilt down` afterwards. Done after the PR opened, not before as the `/develop` skill requires: a process miss, recorded here. |
| Review | Second-model review of the diff (Claude Sonnet 5.5) | 14 findings, all resolved | See *Second-model review* above: 4 blocking, fixed test-first in PR #85 |
| `dx:ci-duration` | `docs` job timing | 6 s | Run 47301468107; the job runs in parallel, so the p50 (2 min 1 s) is unchanged |

## Knowledge updates (System 5)
- ADR-0005: test-set location, the never-under-`docs/` rule, the scorer, updated fitness functions.
- Test-set README.
- Exception register row.
- Issue #78's last criterion reworded; comment on #79.

## Raising capability
- **Pair with:** whoever builds #79. The findings format and the match rule are theirs to meet, so they should review the README before #79 starts.
- **What they learn:** how to write an evaluation set before the model, and why each threshold boundary is tested on both sides.
- **Share afterwards:** the README as a worked example of "prove the AI before it runs", linked from epic #76.

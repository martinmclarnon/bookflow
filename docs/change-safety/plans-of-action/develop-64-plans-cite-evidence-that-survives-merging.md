# develop #64: Plans cite evidence that survives merging

Issue: [#64 S10.7](https://github.com/martinmclarnon/bookflow/issues/64), epic [#45 E10](https://github.com/martinmclarnon/bookflow/issues/45) · Branch: `develop/64-plans-cite-evidence-that-survives-merging` · From: main@ce1cd55 · Date: 2026-12-03

## Task brief
- **Why (market rationale / value):** a plan's value is that someone can follow its evidence later without asking the author. PR #63 was rebase-merged, so its commits got new hashes. The #57 plan still cites `ff2a551`, which isn't on `main`. The link works today only because local clones still hold the old branch's objects. It breaks silently once they're gone. Epic #45: a requirement can be made ready from the repo alone.
- **What (outcome):** every commit cited in a plan or ADR is reachable from `main`, and a test fails when one isn't.
- **Who (users / personas):** a future engineer or reviewer reading a plan; the Tech Lead checking evidence.
- **Scope:** fix the stale reference, write the citation rule, add the check, and record the #57 Done exception in the repo.
- **DoR status:** Ready. Two documented exceptions (Runtime Truth, observability: docs and test only) agreed by the Product Owner, 2026-12-03.
- **Systems touched:** 2 Change Safety (a new check), 5 Knowledge (plan rule, #57 record).
- **Platforms affected:** none.
- **Risks and unknowns:**
  - **Shallow clones.** The check needs `main`'s history. A CI checkout with `fetch-depth: 1` would make every hash look missing. The test must say so in its failure message rather than report a false stale reference, and #17 must check out full history.
  - **False positives.** A hex-looking word that isn't a commit. Mitigated by the matching rule (below) and checked against all current docs: only the two real hashes match.
  - **Naming a stale hash on purpose.** This plan has to name `ff2a551` to describe the defect. Handled by an allowlist of hashes that are mentioned but not cited, each with a reason (step 2).

## Acceptance criteria → tests (written first)

All functional: no security, scalability or performance criteria apply to a documentation rule and a read-only check.

| AC | Given / When / Then | Type | Test name / location | Level |
|---|---|---|---|---|
| AC1 | Given the #57 plan, When read, Then every commit it cites is reachable from `main`, and PR #63 is cited with it | Functional | `test_cited_commits_on_main` in `docs/tests/operating-model.test.sh` | Docs test |
| AC2 | Given the plan-of-action README, When read, Then it says to cite evidence by pull request number, and a commit only by its hash on `main` | Functional | `test_plan_format_documented` (extended) | Docs test |
| AC3 | Given any plan or ADR, When the docs test runs, Then it fails if a cited commit isn't reachable from `main`, and it uses reachability, not existence. A hash may be mentioned without being cited only if it's in the allowlist with a reason | Functional | `test_cited_commits_on_main`, `test_non_citations_have_reasons`; mutation checks with this branch's own plan commit (exists, not on `main`) and a made-up hash | Docs test |
| AC4 | Given the #57 Done exception, When this change merges, Then it is recorded in the #57 plan's Definition of Done evidence | Functional | `test_57_done_exception_recorded` | Docs test |

## Plan of action (TDD)

1. **Walking skeleton / riskiest assumption:** the reachability check itself. Write `test_cited_commits_on_main` and confirm it goes **red** on today's `main` because of `ff2a551`. Confirm it would wrongly pass if it only checked existence (`git cat-file -e ff2a551` succeeds locally). This proves the test detects the real defect.
2. **AC3 (the check):** in `docs/tests/operating-model.test.sh`:
   - Find candidate hashes in `docs/**/*.md` and `architectural-decision-records/*.md`: whole words of 7–40 lowercase hex characters, with at least one digit and one letter.
   - Resolve the base ref: `origin/main` if present, else `main`.
   - If the repo is shallow (`git rev-parse --is-shallow-repository` prints `true`), **fail with "needs full history (fetch-depth: 0)"**, not with "stale reference".
   - Skip hashes listed in `docs/tests/known-non-citations.txt`: hashes that a document mentions but doesn't cite as evidence. One per line, `<hash>  <file>  <reason>`. Start it with `ff2a551`, scoped to this plan.
   - **Changed during green:** the allowlist was first designed as global (`<hash>  <reason>`). The tests showed that listing `ff2a551` also silenced the real stale citation in the #57 plan before it was fixed. `test_cited_commits_on_main` passed while the defect was still there. Each entry is now scoped to one file, so it can't hide the same hash cited elsewhere; `test_non_citations_have_reasons` also requires the file to exist.
   - For each other hash, run `git merge-base --is-ancestor <hash> <base>`. Report each that isn't reachable, with file and line.
   - `test_non_citations_have_reasons`: every allowlist line has a hash and a non-empty reason.
3. **AC2 (the rule):** extend `test_plan_format_documented` to require the citation rule (red). Then add a **"Citing evidence"** section to `docs/change-safety/plans-of-action/README.md`, and make the *Order of commits* step 3 cite the PR (green).
4. **AC1 (the fix):** in the #57 plan, replace "plan committed first in `ff2a551`" with the PR and the hash on `main`: "plan committed first (PR #63; on `main` as `01fa229`)". The check goes green.
5. **AC4 (the record):** write `test_57_done_exception_recorded` (red). Then add the exception to the #57 plan's Definition of Done evidence: Done set without CI proof, why, and agreed by the PO on 2026-12-03 (green). Also update the #57 row in the telemetry exception register from "approved when its PR is approved" to "approved: PR #63 merged, 2026-12-03", so the record is true.
6. **Exception register:** add a row for #64 (docs and test only; agreed by the PO, 2026-12-03).
7. **Refactor:** the hash-matching rule lives in one function, so plans and ADRs use the same definition. Run the whole suite. Mutation-check AC3 by inserting (a) this branch's own plan commit hash, which exists locally but isn't on `main`, and (b) a made-up hash. Both must turn the test red.
8. **Instrumentation (System 4):** documented exception. Nothing runs or emits.
9. **Deployment safety (System 3):** not deployed. Rollback is reverting the merge commit. No migrations.

## Engineering decisions

### TDD
- **Decision:** the new test is written first and must fail on today's `main` for the real reason (`ff2a551`), before any document changes.
- **Why:** a check that has never failed hasn't proven it can detect the defect.
- **Example:** `test_cited_commits_on_main` red with `develop-57-operating-model-docs.md:149 ff2a551 not on origin/main`; green after step 4.

### SRP (Single Responsibility)
- **Decision:** one function finds candidate hashes; one test checks reachability; one test checks the allowlist. The citation rule lives only in the plan README.
- **Why:** the matching rule will change if false positives appear; it should change in one place.
- **Example:** `hash_candidates` (find), `test_cited_commits_on_main` (verify), `test_non_citations_have_reasons` (allowlist) in `operating-model.test.sh`.

### KISS (Keep It Simple Silly)
- **Decision:** `grep` and `git merge-base --is-ancestor` in the existing bash test. No new tool, no link checker, no GitHub API call.
- **Why:** it runs offline anywhere the repo is cloned with history, and CI can call it unchanged.
- **Rejected alternatives:**
  - Querying GitHub to check each commit is in a merged PR. It needs a network and a token, and answers a different question.
  - Inline markers in documents to say "not a citation". They clutter every document, and are easy to copy by accident. A single allowlist file with reasons is visible in review.
- **Example:** `git merge-base --is-ancestor ff2a551 origin/main` exits 1 → reported.

### YAGNI (You Are Not Going To Need It)
- **Decision:**
  - Don't check every plan's section format: the story doesn't ask for it, and the current check covers #57 only.
  - Don't change the repo's merge settings.
  - Don't rewrite history.
- **Why:** none is needed to make citations trustworthy.
- **Example:** `test_plan_present` still checks only the #57 plan.

### O11y (observability)
- **Decision:** documented exception; no spans, metrics, logs or dashboard. Recorded in the telemetry exception register.
- **Why:** documentation and a test only; nothing runs in production.
- **Example:** register row: `2026-12-03 | #64 | All signals | Docs and test only | Product Owner, 2026-12-03`.

### Secure
- **Decision:** only tokens matching `[0-9a-f]{7,40}` are passed to `git`, so document content can't inject options or shell. The test only reads.
- **Why:** the test feeds text from documents into a command.
- **Example:** a token like `--output=x` can't match the pattern, so it never reaches `git merge-base`.

### Scalable
- **Decision:** one `git merge-base` call per distinct hash; the cost grows with citations, not repository size.
- **Why:** plans accumulate, one per story.
- **Example:** two distinct hashes today, so two calls.

### Performant
- **Decision:** the suite stays under one second.
- **Why:** it will run on every PR once CI exists (#17), and `dx:ci-duration` is a measure.
- **Example:** 0.41 s before (measured for #57); 0.69 s after (`/usr/bin/time -p`, 2026-12-03). Still under one second.

### NFRs (non-functional requirements)
- **Decision:**
  - **Maintainability:** the failure message names the file, the line, the hash and the fix ("cite the PR, or the hash on main").
  - **Portability:** works on macOS bash 3.2 and Linux bash 5.
  - **Recoverability:** revert the merge commit.
- **Why:** a check that fails without saying how to fix it gets switched off.
- **Example:** `FAIL test_cited_commits_on_main: develop-57-operating-model-docs.md:149 ff2a551 is not on origin/main. Cite the PR, or the commit's hash on main.`

## Scope

### In scope
- **Stale reference fixed.** Example: #57 plan AC5 row reads "plan committed first (PR #63; on `main` as `01fa229`)".
- **Citation rule.** Example: a "Citing evidence" section in `plans-of-action/README.md`.
- **Reachability check.** Example: `test_cited_commits_on_main` in `docs/tests/operating-model.test.sh`.
- **Allowlist of mentioned-not-cited hashes, scoped per file.** Example: `docs/tests/known-non-citations.txt` lists `ff2a551` for this plan only.
- **#57 Done exception recorded in the repo.** Example: a row in the #57 plan's Definition of Done evidence.
- **Exception register.** Example: a row for #64, and the #57 row marked approved.

### Not in scope
- **CI that runs the test with full history:** #17. Its checkout must use `fetch-depth: 0`; noted here and in the test's failure message.
- **Changing the merge method** on GitHub: a team decision, not needed for this outcome.
- **Format checks for every plan:** not asked for; raise a story if wanted.
- **Hashes in files outside `docs/` and `architectural-decision-records/`**, for example the root README: none exist today.

## Environment data

No data requirement. The test reads the repository's own files and git history. It needs `main`'s history present: a full clone locally, and `fetch-depth: 0` in CI (#17).

## Clash check

- **Epic stories read** (#45, full text):
  - #57: closed. Its plan is edited here; nobody else touches it.
  - #58: six new ADRs in `architectural-decision-records/`.
  - #59: C4 diagrams and `docs/architecture/c4.md`.
  - #60: market brief, personas, links on epics.
  - #61: `docs/platforms/reference-local-stack.md`.
  - #62: a CI step and script for the doc-to-code ratio, its classification "written down and tested", and the review checklist.
- **Other branches and open PRs:** none (2026-12-03, `clash-check.sh`).
- **Overlaps found:**
  - **`docs/tests/operating-model.test.sh`, the list of tests at the end of the file → #62.** Same spot, in the future: #62 will likely add a test there. Not started, and it depends on #17. **Action:** note only. The list is a hotspot that every docs test appends to. A mitigation would be to discover `test_*` functions automatically instead of listing them. Not built here (YAGNI); raise it if a conflict happens.
  - **`docs/runtime-truth/telemetry-standard.md` → #46, #49, #15** (other sections) **and #58–#61** (likely exception rows). Different sections now. The exception register table is a hotspot that every docs-only story appends to. **Action:** note only. Keep this PR's edit to one appended row and the one #57 row.
  - **The citation rule → #58.** Semantic: the six new ADRs are scanned by the check. **Action:** none needed. The failure message states the rule and the fix.
  - **Full git history → #17 (CI, epic E3).** Semantic, and a real future clash: #17's criteria don't mention running the docs tests or checkout depth. With the default shallow checkout, `test_cited_commits_on_main` fails on every PR. **Action:** comment posted on #17 asking it to run `bash docs/tests/operating-model.test.sh` with `fetch-depth: 0` ([comment](https://github.com/martinmclarnon/bookflow/issues/17#issuecomment-7379902305)), approved by the Product Owner on 2026-12-03.
- **Re-checked before PR:** 2026-12-03, `clash-check.sh` again: still no other branches or open PRs; `main` hasn't moved since the branch was created. Overlaps unchanged.

## Change Safety gates (System 2)
- [ ] Analysis checks: `bash -n` on the test script; the suite passes; mutation checks (this branch's plan commit, and a made-up hash) turn `test_cited_commits_on_main` red; an allowlist line without a reason turns `test_non_citations_have_reasons` red.
- [ ] PR slicing: one PR. Commits in order: this plan; tests (red); docs (green); evidence.
- [ ] Review focus:
  - the matching rule's false positives and false negatives
  - the shallow-clone failure message
  - that no new citation in this PR uses a branch-only hash

## Definition of Done evidence

| AC | Test | Result | Evidence |
|---|---|---|---|
| AC1 | `test_cited_commits_on_main` | ✅ pass | Red on the #57 plan's stale reference (line 149); green after it cites PR #63 and the `main` hash `01fa229` |
| AC2 | `test_plan_format_documented` | ✅ pass | Red without "Citing evidence"; green after the README section was added |
| AC3 | `test_cited_commits_on_main`, `test_non_citations_have_reasons` + mutation checks | ✅ pass | Each mutation turned the tests red, and restoring it turned them green: (a) this branch's own plan commit, which exists locally but isn't on `main`; (b) a made-up hash; (c) an allowlist line with no reason; (d) an allowlist entry for one file doesn't hide the same hash cited in another. A shallow clone fails with "needs full history (fetch-depth: 0)" |
| AC4 | `test_57_done_exception_recorded` | ✅ pass | Red before; green after the #57 plan recorded the Done exception |

Run: `bash docs/tests/operating-model.test.sh` → `PASS: all tests` in 0.69 s (2026-12-03, local; no CI until #17).

This plan cites its own commits by PR number only, following the rule it introduces.

## Knowledge updates (System 5)
- `docs/change-safety/plans-of-action/README.md`: "Citing evidence" section.
- `develop-57-operating-model-docs.md`: corrected reference; Done exception recorded.
- `docs/runtime-truth/telemetry-standard.md`: #64 row; #57 row marked approved.
- No ADR: this is a documentation convention, not a structural decision.

## Raising capability
- Pair with whoever writes the CI workflow (#17): walk through why the checkout needs full history, using this test's failure as the example.
- Share afterwards: one paragraph for the team on rebase merges changing hashes, and why plans cite PRs.

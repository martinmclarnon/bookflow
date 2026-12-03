# develop #70: Vulnerabilities can be reported privately and are flagged automatically

Issue: [#70 S3.7](https://github.com/martinmclarnon/bookflow/issues/70), epic [#3 E3](https://github.com/martinmclarnon/bookflow/issues/3) · Branch: `develop/70-vulnerabilities-reported-privately` · From: main@03279b8 · Date: 2026-12-03

## Task brief
- **Why (market rationale / value):** BookFlow is a public repository. Until today, someone who found a vulnerability could only report it in a public issue, which discloses it to everyone before a fix exists. Known-vulnerable dependencies weren't flagged, and nobody owned the findings or had a deadline. Epic #3: every change is proven safe before it merges, and that includes the dependencies it brings.
- **What (outcome):**
  - a published security policy, which GitHub shows in the Security tab
  - a private reporting route
  - every new security finding has an owner and a deadline set by its severity
  - the repository says where its knowledge lives, now the wiki is off
- **Who (users / personas):** a security researcher reporting a flaw; the maintainer, acting as DevSecOps, triaging findings; any engineer looking for where knowledge lives.
- **Scope:** `docs/SECURITY.md`, a Security findings section in `analysis-rules.md`, a knowledge-location note in `docs/README.md`, and their tests. Detail in Scope below.
- **DoR status:** Ready (set by the PO, 2026-12-03). Response times were set by the PO at the DoR gate. Documented exceptions agreed by the PO: market brief (#60), observability (docs and settings only), platform record (#61). The two settings (Dependabot alerts, private vulnerability reporting) were enabled earlier under their own documented exception; see #70's comments.
- **Systems touched:** 2 Change Safety (triage rules), 4 Runtime Truth (the alert baseline), 5 Knowledge (policy, rules, where knowledge lives).
- **Platforms affected:** GitHub repository settings only. The platform record (#61) isn't written yet.
- **Risks and unknowns:**
  - **GitHub only reads the policy from the default branch.** SEC2 can't be proven until after merge. The riskiest assumption is that GitHub recognises `docs/SECURITY.md`: its documentation lists the repository root, `docs/` and `.github/` as valid places. If the Security tab doesn't show it after merge, the fallback is to move it to `.github/`, in a follow-up PR.
  - **F3 wording corrected.** "Knowledge lives only in `docs/`" contradicted `docs/README.md`'s own section "Knowledge that lives outside `docs/`" (ADRs, C4, events, dashboards, k6). Now: "Knowledge lives only in this repository: in `docs/` and the locations listed in this file. Never in the GitHub Wiki." Agreed by the PO with this plan, 2026-12-03, and written into #70's F3.
  - **The deadlines start at merge.** From then on, a new critical alert must be fixed or dismissed within 14 days. The 136 alerts that already existed are #74's.

## Acceptance criteria → tests (written first)

Order: security → functional. No scalability or performance criteria apply to a policy document and its rules.

| AC | Given / When / Then | Type | Test name / location | Level |
|---|---|---|---|---|
| SEC1 | `docs/SECURITY.md` states: supported versions (`main` only), private reporting only (with its link, never public), acknowledged within 5 working days and assessed within 15, and the fix-then-publish path | Security | `test_security_policy` in `docs/tests/operating-model.test.sh` | Docs test |
| SEC2 | GitHub shows the policy in the Security tab | Security | GraphQL `isSecurityPolicyEnabled` is `true`, and `securityPolicyUrl` ends `docs/SECURITY.md` (baseline today: `false`, `null`) | API check, after merge |
| SEC3 | private vulnerability reporting is enabled | Security | `gh api repos/martinmclarnon/bookflow/private-vulnerability-reporting` returns `{"enabled":true}` | API check |
| SEC4 | Dependabot alerts are enabled | Security | `gh api repos/martinmclarnon/bookflow/vulnerability-alerts` returns 204 | API check |
| F1 | `analysis-rules.md` has a Security findings section covering where findings live, who triages, the deadlines (critical 14 days, high 30, medium 90, low at the next refresh), the dismissal rule, and that the deadlines apply from #70's merge, with #74 handling earlier alerts | Functional | `test_security_triage_rules` | Docs test |
| F2 | `analysis-rules.md`'s status line says the Security findings section is policy (#70) and the tool table is #67's | Functional | `test_security_triage_rules` | Docs test |
| F3 | `docs/README.md` says knowledge lives only in this repo (`docs/` and the listed locations), never in the Wiki, which is disabled; it links `SECURITY.md` | Functional | `test_readme_knowledge_only_in_repo` | Docs test |

## Plan of action (TDD)

For each step: red (the failing test) → green (the simplest change that passes) → refactor (SRP / KISS / YAGNI).

1. **Walking skeleton / riskiest assumption:** GitHub recognising `docs/SECURITY.md` can only be proven after merge (SEC2). Before merge, check that GitHub's documentation lists `docs/` as a valid location, and record the fallback (`.github/`). Record the baseline: `isSecurityPolicyEnabled: false`.
2. **SEC1:**
   - Red: write `test_security_policy`. It fails because `docs/SECURITY.md` is missing.
   - Green: write `docs/SECURITY.md`, short and in plain English for an outside researcher. It covers:
     - **Supported versions:** `main` only.
     - **Reporting:** the private advisory link.
     - **Where not to report:** a public issue, discussion or PR, or the wiki (which is disabled).
     - **What to include:** affected file or endpoint, steps to reproduce, impact.
     - **Response times:** acknowledged in 5 working days, assessed in 15.
     - **What happens next:** fixed through a PR, then the advisory is published and the reporter credited if they want.
   - Refactor: one page; no bounty or legal text (YAGNI).
3. **F1, F2:**
   - Red: write `test_security_triage_rules`.
   - Green: add a **Security findings** section to `analysis-rules.md`. It covers:
     - where findings live (the Security tab)
     - who triages them (the maintainer as DevSecOps)
     - the deadline table by severity, from when the alert opens
     - the dismissal rule (a reason plus a linked comment)
     - the start date (#70's merge) and #74 for earlier alerts
   - Change only the status line to "Partly tailored". Leave the tool table to #67.
4. **F3:**
   - Red: write `test_readme_knowledge_only_in_repo`.
   - Green: add the knowledge-location rule to `docs/README.md`'s Rules (wiki disabled 2026-12-03, and why), and add `SECURITY.md` to the map.
5. **Instrumentation (System 4):** documented exception (agreed in the DoR). Nothing runs or emits. Add the #70 row to the exception register in `docs/runtime-truth/telemetry-standard.md`. Alert counts come from the Dependabot API.
6. **Settings evidence (SEC3, SEC4):** re-run both API checks on the branch and record the results in the DoD table.
7. **Deployment safety (System 3):** nothing is deployed. Rollback: revert the PR; both settings can be switched off with the same API calls (`DELETE`).
8. **Refactor and re-check:**
   - Run both test suites.
   - **Local verification (developer experience):** start the platform with Tilt over Docker Compose, as a developer would. Check that every service comes up healthy and the storefront loads its books, then verify each AC and the DoR against the running repository. For this story nothing in the runtime changes, so this proves the change breaks nothing; the docs ACs are checked by the tests. Results are recorded in the DoD table. *(Workflow rule from the PO, 2026-12-03: every `/develop` verifies locally on the running platform before its PR.)*
   - **Second-model review:** a reviewer on a different model reads the PR diff against #70's ACs and this plan. Each finding is fixed, or recorded here with the reason it wasn't. *(Workflow rule from the PO, 2026-12-03.)*
   - Re-run the clash check.
   - Rebase onto `origin/main` if it moved (required now: #68 makes branches be up to date).
   - Open the draft PR.
   - Run the CI gate.
9. **After merge:** check SEC2 (GraphQL), and record it in the plan through a small follow-up PR, as for #17.

## Clash check
- **Epic stories read:** every story in #3.
  - #17: done.
  - #18: Dockerfiles.
  - #20 (Dependabot updates): its update PRs will be the main way findings get fixed within these deadlines.
  - #67 (code analysis): tailors `analysis-rules.md`'s tool table, and its SEC3 is the dismissal rule this story cites.
  - #68: required check, now live.
  - #72 (Gradle services in the dependency graph): when it lands, Gradle alerts start under these deadlines.
  - #73 (branch and merge policy docs).
  - #74 (existing alerts): depends on this story's rules.
- **Other branches and open PRs:** `develop/17-ci-builds-and-tests-the-platform-on-prs` and `develop/17-record-done-evidence` remain on the remote, but both belong to merged PRs (#69 and #71). Their content is already on `main`; the older one only lacks #71's plan update. No clash. They can be deleted (the maintainer's call).
- **Overlaps found:**
  - **`analysis-rules.md` → #67, same file, different sections:** this story adds a new section and changes only the status line. #67 tailors the tool table and will set the status line to fully tailored. Whichever goes second rebases. The #67 story already lists the file; no comment needed.
  - **Deadlines → #72, semantic:** once #72 makes the services visible, their alerts appear and the deadlines start for them at once. #72's story already warns that the alert count will jump. Comment posted on #72 with the PO's approval, 2026-12-03: the first batch of Gradle alerts may go to #74 rather than start under the deadlines on day one.
  - **Deadlines → #74, semantic:** #74 exists because of this rule, and its body says so.
  - **`docs/tests/operating-model.test.sh` → #66, hotspot:** this story adds tests and their calls at the end of the runner list. #66 isn't started. Note only.
  - **Telemetry exception register → hotspot (same lines):** one row appended. No branch in flight. Note only.
- **Re-checked before PR:** 2026-12-03. `main` still at 03279b8, so no rebase was needed. **New: draft PR #82** (`develop/77-ai-reviewer-design-recorded`, #77) touches the **same lines**: a row at the end of the telemetry exception register, plus tests and runner calls at the end of `operating-model.test.sh`. Every change in both branches is an addition, and nothing in either contradicts the other. **Decision (Product Owner, 2026-12-03):** open #70 now; whichever of #70 and #82 merges second rebases onto `main` and keeps both rows and both sets of tests. The ruleset (#68) requires it to be up to date anyway. The two `develop/17-*` branches still belong to merged PRs, so no clash there.

## Change Safety gates (System 2)
- [ ] **Analysis:** CI runs the docs tests and the CI workflow tests. No code changes, so there's nothing for #67's tools to scan yet.
- [ ] **PR slicing:** one PR. The policy, the rules and the README note belong together.
- [ ] **Review focus:**
  - Security: no internal detail in `SECURITY.md` that helps an attacker; the reporting link is correct.
  - Correctness: the deadlines match what the PO agreed, and their start date is unambiguous.

## Engineering decisions

### TDD
- **Decision:** one docs test per document, each written first and failing because the content is missing. The settings and the Security-tab display are proven by API calls, which are recorded as evidence.
- **Why:** the deadlines are policy that people depend on. A test stops a later edit from quietly removing or changing them.
- **Example:** `test_security_policy` red with `missing docs/SECURITY.md`; green when the file states `5 working days` and `15 working days`.

### SRP (Single Responsibility)
- **Decision:** `SECURITY.md` is for outside reporters only. `analysis-rules.md` is for the team's handling of findings. `docs/README.md` says where knowledge lives. Each fact has one home, and the others link to it.
- **Why:** a researcher shouldn't need to read internal triage rules, and the deadlines shouldn't be repeated in two places.
- **Example:** `SECURITY.md` links to the Security tab's private reporting page but doesn't repeat the 14/30/90-day table, which stays in `analysis-rules.md`.

### KISS (Keep It Simple Silly)
- **Decision:** a short Markdown policy and a table.
- **Why:** a solo maintainer must be able to follow it.
- **Rejected:**
  - an issue-form template for security reports (private reporting already has a form)
  - automation to track deadlines (the Security tab shows each alert's age)
- **Example:** the deadline table has four rows, one per severity.

### YAGNI (You Are Not Going To Need It)
- **Decision:** not built:
  - a bug bounty
  - a PGP key for encrypted email
  - a CVE-numbering process
  - a script that counts deadline breaches
- **Why:** none is needed for a demo project to receive and handle reports privately. Breach reporting can come if deadlines are missed in practice.
- **Example:** `SECURITY.md` has no email address; private reporting is the only route.

### O11y (observability)
- **Decision:** documented exception; no spans, metrics, logs or dashboard. The signal is Dependabot's alert data, queried by API.
- **Why:** documentation and repository settings only; nothing runs or emits.
- **Example:**
  - Query: `gh api "repos/martinmclarnon/bookflow/dependabot/alerts?state=open" --jq 'group_by(.security_advisory.severity)'`.
  - Register row: `2026-12-03 | #70 | All signals | Docs and repository settings only; alert counts come from the Dependabot API | Product Owner, 2026-12-03`.

### Secure
- **Decision:**
  - **Disclosure before a fix:** private reporting only; public channels named as the wrong place.
  - **Reports lost or ignored:** response times with a named owner.
  - **Findings left open:** deadlines by severity.
  - **Silent dismissals:** a reason plus a linked comment is required.
  - **The policy itself leaking detail:** it describes how to report, not how the system is built.
- **Why:** on a public repository, the reporting route is the first control.
- **Example:** `test_security_policy` requires the advisory link `security/advisories/new` and the phrase "never a public issue".

### Scalable
- **Decision:** the deadlines are per finding, so they keep working as #72 and #67 add more sources of findings.
- **Why:** alert volume will grow when the Gradle services become visible.
- **Example:** a high-severity Gradle alert from #72 gets the same 30-day deadline as a frontend one.

### Performant
- **Decision:** not applicable to the product. For the process, the measure is how quickly findings are handled against the deadlines, which the Security tab shows per alert.
- **Why:** there's no runtime path.
- **Example:** a critical alert opened on day 0 must be closed or dismissed by day 14.

### NFRs (non-functional requirements)
- **Availability:** private reporting depends on GitHub, which is accepted.
- **Recoverability:** the documents are in git. The settings are restored with the same API calls used to enable them.
- **Accessibility:** plain-English policy with short sentences, written for researchers whose first language may not be English.
- **Maintainability:** each document has one owner role, as `docs/README.md` already defines.
- **Example:** `gh api -X PUT repos/martinmclarnon/bookflow/private-vulnerability-reporting` restores reporting if it's switched off by mistake.

## Scope

### In scope
- **`docs/SECURITY.md`:** the policy GitHub shows in the Security tab.
- **`docs/change-safety/analysis-rules.md`:** a Security findings section and the status line.
- **`docs/README.md`:** the knowledge-location rule (wiki disabled) and a link to `SECURITY.md`.
- **`docs/tests/operating-model.test.sh`:** `test_security_policy`, `test_security_triage_rules`, `test_readme_knowledge_only_in_repo`.
- **`docs/runtime-truth/telemetry-standard.md`:** the #70 exception row.
- **This plan.**

### Not in scope
- **Automatic update and security-fix PRs:** #20.
- **Code scanning and the tool table** in `analysis-rules.md`: #67.
- **Triage of the 136 alerts that existed before this story:** #74.
- **Gradle services in the dependency graph:** #72.
- **A bug bounty, PGP key or CVE process:** not needed (YAGNI); no story.

## Environment data

No data requirement: documents and repository settings only.

| Environment | Data needed | Source (seed, fixture, generated, backup) | Concrete example |
|---|---|---|---|
| Local developer stack | none | n/a | n/a |
| CI | none | n/a | the docs job runs the new tests |
| Reference / production | none | n/a | n/a |

## Definition of Done evidence

| AC | Test | Result | Evidence |
|---|---|---|---|
| SEC1 | `test_security_policy` | pass | Red first (file missing), then green. Mutation-checked: widened supported versions, "privately" removed, acknowledgement time changed. Passed in CI on PR #83 (run [47165720286](https://github.com/martinmclarnon/bookflow/actions/runs/47165720286)). |
| SEC2 | GraphQL `isSecurityPolicyEnabled` | pass (after merge) | 2026-12-03, after PR #83 merged: `isSecurityPolicyEnabled: true`. **The AC's predicted URL was wrong:** `securityPolicyUrl` is GitHub's own page, `…/bookflow/security/policy`, not a URL ending `docs/SECURITY.md`. That page renders `docs/SECURITY.md`: it names the file and shows its text ("Only the `main` branch is supported", 5 and 15 working days, the advisory link). |
| SEC3 | private-vulnerability-reporting API | pass | `{"enabled":true}`, 2026-12-03 (enabled under the documented exception, re-checked before the PR) |
| SEC4 | vulnerability-alerts API | pass | HTTP 204, 2026-12-03 (same) |
| F1, F2 | `test_security_triage_rules` | pass | Red first, then green. Mutation-checked: critical deadline, dismissal comment, earlier alerts moved off #74. Passed in CI on PR #83. |
| F3 | `test_readme_knowledge_only_in_repo` | pass | Red first, then green. Mutation-checked: "or in the GitHub Wiki". Passed in CI on PR #83. |
| Local | platform up through Tilt; storefront loads books | pass | See *Local verification* below. |
| Review | second-model review of the diff | done | Reviewer on Sonnet (this work: Opus), 2026-12-03. Findings and outcomes in *Second-model review* below. |
| Done | `ci-gate.sh`: every check on the PR passed | pass | Run [47165579430](https://github.com/martinmclarnon/bookflow/actions/runs/47165579430) passed. PR #83 was marked ready and #70 moved to Done, 2026-12-03. Marking it ready started run [47165720286](https://github.com/martinmclarnon/bookflow/actions/runs/47165720286), which also passed; while it was pending GitHub blocked the merge (#68's rule working). Rebase-merged by the maintainer. First run on `main` after the merge: [47167754682](https://github.com/martinmclarnon/bookflow/actions/runs/47167754682), every job passed. |

## Local verification

2026-12-03, on the branch at the commit before this record. Run on the maintainer's Mac: macOS 12.7.6, Intel, Docker Desktop 4.41.2 (Engine 28.1.1, 8 CPUs, 12 GB), Tilt v0.33.4.

**Getting there took a detour, now raised as #75.**
- The installed Docker Desktop 4.43.1 won't start on macOS 12: it needs macOS 13.
- Colima was tried. On macOS 12 it needs QEMU, which Homebrew had to compile from source; that was stopped after about an hour.
- **Docker Desktop 4.41.2** is the last release for macOS 12. It was downloaded from Docker's server (`desktop.docker.com/mac/main/amd64/191736/Docker.dmg`) and verified before install:
  - SHA-256 `51a14a53808659f02b48f571dcf0e3cdb03a7e69cc51cc9ecb519bf6b10403df`
  - signed by Developer ID Application: Docker Inc (9BNSXJN65R), notarised, accepted by Gatekeeper
  - minimum macOS 11.0

**What was checked:**

| Check | Command | Result |
|---|---|---|
| Every Tilt resource ready | `tilt get uiresources` | all `ok` (19 resources). First start about 25 min, mostly Gradle builds inside the images (E7's inner-loop problem). |
| Containers | `docker ps` | all up; Kafka, Postgres ×2, Mongo, AKHQ, otel-lgtm and create-order-command report *healthy* |
| Storefront journey | headless Chrome render of http://localhost:8083 | the DOM lists books ("The Great Gatsby", "To Kill a Mockingbird") |
| Storefront → BFF wiring | bundle `app.*.js`; request with `Origin: http://localhost:8083` | the bundle calls `localhost:8082/n86e5252c4bve2egkraw/v1/q91ts0d5hix47glh552o`; the BFF returns 200 with `Access-Control-Allow-Origin: http://localhost:8083` |
| Inventory BFF | `curl …:8082/…?size=3&page=0` | 200, books returned |
| Blog BFF | `curl …:8081/…` | 200, posts returned |
| Grafana | `curl :3000/api/health` | 200 |

**Against the ACs and the DoR:**
- This story changes no runtime, so the platform result proves it **breaks nothing**. The documentation ACs are proven by the docs tests, which pass locally and in CI.
- The DoR's context of change ("no product runtime change") holds: the branch changes only files under `docs/`.
- The settings ACs (SEC3, SEC4) were re-checked by API on the same day.

**Found on the way (not caused by this story):**
- **Zookeeper reports *unhealthy*.** Its healthcheck sends `ruok`, which `cp-zookeeper:7.0.1` rejects ("not in the whitelist"). It has been in `docker-compose.yaml` since the initial commit. Zookeeper works (Kafka connected), and #41 (Kafka without Zookeeper) removes it.
- **k6 started on its own** when its image built, despite `TRIGGER_MODE_MANUAL`, so the stack was under 2 req/s of order load during the checks. That's harmless here; the README says load is started by hand.

## Second-model review

A reviewer on a different model (Sonnet; the work was done on Opus) read the full diff against #70's ACs and this plan, and ran both test suites. It confirmed the advisory URL, the wiki setting, every agreed value, the README numbering and the telemetry row. Its findings, each checked before acting:

| # | Finding | Severity | Outcome |
|---|---|---|---|
| 1 | Dismissal reasons named were code scanning's ("false positive", "won't fix", "used in tests"); Dependabot's differ ("fix started", "inaccurate", "no bandwidth", "not used", "tolerable risk"), and GitHub makes the dismiss comment optional | Medium | **Fixed.** "GitHub's reason for that alert type", both lists given, and the comment required by this project, with dismissals lacking one reopened |
| 2a | The deadline start ("when the alert opens") and its scope ("findings raised after #70 merges") weren't tied together | Medium | **Fixed.** "Alerts opened after #70 merges (from the date of its merge commit on `main`)" |
| 2b | GitHub labels medium as "moderate" | Medium | **Fixed.** "Medium (GitHub: moderate)" |
| 2c | No fix deadline for an accepted outside report | Medium | **Fixed after a PO decision (2026-12-03).** Accepted outside reports get the same deadlines by severity, counted from acceptance; the reporter is told the planned fix date (a low-severity date is agreed with them). Tests extended first; written into #70's SEC1 and F1. |
| 3 | Test patterns too loose (`'reason'`, `'#67'`, `` '`main`' `` matched anywhere) | Medium | **Fixed.** Patterns anchored to the line that states each rule. Seven mutations (widened supported versions, "privately" removed, acknowledgement time, critical deadline, dismissal comment, earlier alerts moved off #74, wiki allowed) each turn a test red. The #74 one was missed at first and the pattern tightened again. |
| 4 | "The project has no wiki" reads oddly to a researcher | Low | **Fixed.** Removed |
| 5 | "Only the maintainer can see" is inaccurate; admins and security managers can too. No fix-date expectation for reporters | Low | **Fixed**: maintainers and security managers; the fix-date expectation is covered by 2c. |
| 6 | Plan step 8 not yet done | Low | Expected at review time; done below |
| 7 | `test_links_resolve` checks files, not `#anchors` | Nit | **Not changed** (YAGNI). The one anchor, `analysis-rules.md#security-findings`, is correct today. |

## Knowledge updates (System 5)
- **`docs/SECURITY.md`:** new.
- **`analysis-rules.md`:** Security findings section.
- **`docs/README.md`:** knowledge-location rule.
- **Telemetry exception register:** #70 row.
- **No ADR:** this is policy, not an architectural decision.
- **No C4 change:** nothing in the system's structure changes.

## Raising capability
- **Pair:** whoever picks up #74, on reading an alert's dependency path (`dependency.relationship`, `manifest_path`) to decide whether it can reach the shipped bundle before dismissing it.
- **Share afterwards:** the difference between "no alerts" and "not visible", from the Gradle gap that led to #72.

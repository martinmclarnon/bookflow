# develop #17: CI builds and tests the platform on every pull request to main

Issue: [#17 S3.1](https://github.com/martinmclarnon/bookflow/issues/17), epic [#3 E3](https://github.com/martinmclarnon/bookflow/issues/3) · Branch: `develop/17-ci-builds-and-tests-the-platform-on-prs` · From: main@13e1ef1 · Date: 2026-12-03

## Task brief
- **Why (market rationale / value):** today nothing checks a pull request before review. The tests run only inside `docker build`, on a developer's machine, if they remember to. The ruleset on `main` already requires a pull request, and `/develop` keeps PRs as drafts until every check passes. Without CI there are no checks, so there's no proof, and stories can't reach Done honestly. Epic #3: every change is proven before it merges.
- **What (outcome):** every pull request to `main`, and every push to `main`, runs the platform's tests (four Spring Boot services, the frontend build and the docs tests) on GitHub Actions. One summary check, `ci-passed`, reports the result.
- **Who (users / personas):** the maintainer opening PRs; the reviewer, who only sees PRs whose checks passed; the Product Owner, for whom Done means "CI passed".
- **Scope:** one workflow, one tested path-filter script, the wrapper file-mode fix, the ADR, README and Runtime Truth records. Detail in Scope below.
- **DoR status:** Ready (set by the PO, 2026-12-03). Documented exceptions agreed by the PO: Runtime Truth bootstrapping (no `dx:ci-duration` baseline yet; this story creates it), observability (GitHub run history, not Grafana), market brief (#60), platform record (#61). Security and performance criteria added at the DoR gate.
- **Systems touched:** 2 Change Safety (the checks), 3 Deploy & Recover (pipeline as code), 4 Runtime Truth (first `dx:ci-duration` values), 5 Knowledge (ADR-0004, README, this plan).
- **Platforms affected:** GitHub Actions, GitHub-hosted `ubuntu-latest` runners (free for public repositories). No product platform change. The platform record (#61) isn't written yet.
- **Risks and unknowns:**
  - **Found in the baseline: no `gradlew` is executable.** All four are committed as mode `100644`, so `./gradlew` exits 126 on a fresh checkout before any test runs. CI would fail on every service. The fix is a file-mode change only (`git update-index --chmod=+x`), with no content change. It's in scope because the AC requires `./gradlew`.
  - **Gradle version drift (note only).** The wrappers are 8.3 (bff-blog, bff-inventory) and 8.2.1 (create-order-*), but the Dockerfiles build with the `gradle:8.0-jdk17` image. CI uses the wrappers, so CI and `docker build` can disagree. Not fixed here: #39 moves tests out of the image build.
  - **Path-filter proof.** This PR changes the workflow, which (by design) runs every job, so this PR can't show a marketing-only skip. That AC is proven by a unit test of the filter script, and confirmed by the first marketing-only PR after merge.
  - **Cucumber failures.** `execute-bdd-tests` runs the Cucumber CLI through `javaexec`. It must fail the build on a failing scenario. Checked by a mutation run in step 7.

## Baseline (Runtime Truth, before the change)

Run locally on 2026-12-03 from main@13e1ef1: JDK 17.0.7, Node 22.4.0, macOS. These aren't CI numbers. They're the reference the first CI runs are compared against.

| Job | Command | Result | Duration |
|---|---|---|---|
| bff-blog | `./gradlew test execute-bdd-tests` | **exit 126: `gradlew` not executable** | 0 s |
| bff-inventory | same | **exit 126** | 0 s |
| create-order-command | same | **exit 126** | 0 s |
| create-order-audit | same | **exit 126** | 0 s |
| bff-blog | `sh ./gradlew test execute-bdd-tests` (works around the mode) | pass: 1 scenario, 4 steps | 26 s |
| bff-inventory | same | pass: 1 scenario, 4 steps | 43 s |
| create-order-command | same | pass: 1 scenario, 4 steps | 33 s |
| create-order-audit | same | pass: 1 scenario, 3 steps | 32 s |
| frontend | `npm ci && npm run build` | pass | 40 s (build 16 s) |
| docs | `bash docs/tests/operating-model.test.sh` | pass, 13 tests | 0.7 s |

The Gradle times are with a warm local Gradle cache, so the first CI run (cold cache) will be slower. **Coverage is thin:** no service has a JUnit test, and each has one BDD scenario. CI proves those pass; it doesn't make them sufficient. More tests come with each service's stories.

## Acceptance criteria → tests (written first)

Order: security → performance → functional (no scalability criteria: CI load is one PR at a time).

Two kinds of test:
- **Workflow tests:** `.github/tests/ci-workflow.test.sh` reads the workflow and the filter script. Bash and grep, like the docs tests; it runs in CI's docs job.
- **Run evidence:** real CI runs on this PR, linked in the Definition of Done evidence.

| AC | Given / When / Then | Type | Test name / location | Level |
|---|---|---|---|---|
| SEC1 | token is read-only: `permissions: contents: read` at workflow level, no job grants write | Security | `test_permissions_read_only` | Workflow test |
| SEC2 | triggered by `pull_request`, never `pull_request_target` | Security | `test_no_pull_request_target` | Workflow test |
| SEC3 | every `uses:` is pinned to a 40-character SHA with a version comment | Security | `test_actions_pinned_to_sha` | Workflow test |
| SEC4 | no repository secrets used, none in logs | Security | `test_no_secrets_referenced`; run logs show no `***` masking | Workflow test + run |
| PERF1 | a new push cancels the PR's older run | Performance | `test_concurrency_cancels_superseded`; run evidence: two pushes, the first run shows *cancelled* | Workflow test + run |
| PERF2 | unchanged dependencies are restored from cache | Performance | `test_dependency_caching`; run evidence: second run logs a Gradle and an npm cache hit | Workflow test + run |
| F1 | runs on PRs to `main` (opened, synchronize, reopened, ready_for_review) and pushes to `main`; nothing else | Functional | `test_triggers_target_main_only` | Workflow test |
| F2 | each service runs `./gradlew test execute-bdd-tests` in a matrix; frontend runs `npm ci && npm run build` | Functional | `test_service_matrix_and_frontend`, `test_gradlew_executable` (mode `100755` in `git ls-files -s`); run evidence | Workflow test + run |
| F3 | docs job runs the docs tests with `fetch-depth: 0` (#64) | Functional | `test_docs_job_full_history`; run evidence | Workflow test + run |
| F4 | marketing-only change skips store jobs; `ci-passed` always reports | Functional | `test_changed_areas_marketing_only` and siblings (filter script unit tests); `test_ci_passed_always_runs` | Unit + workflow test |
| F5 | any failed job fails `ci-passed`, which names it | Functional | `test_ci_summary_*` (summary script unit tests); run evidence: a deliberately failing BDD step (step 7) | Unit test + run |
| F6 | run durations recorded as the first `dx:ci-duration` values | Functional | `test_ci_duration_recorded` in `docs/tests/operating-model.test.sh` (the SLO row has values and a `gh run list` source) | Docs test |

## Plan of action (TDD)

For each step: red (the failing test) → green (the simplest secure code) → refactor (SRP / KISS / YAGNI).

1. **Walking skeleton / riskiest assumption:** that the services' tests can pass on a clean Ubuntu runner at all.
   - Red: `test_gradlew_executable` fails (all four are `100644`).
   - Green: `git update-index --chmod=+x` on the four `gradlew` files. File mode only; contents unchanged.
   - Push a minimal workflow (checkout, setup-java 17, one service) and confirm one service goes green on GitHub. Everything after this builds on proven ground.
   - **Changed during step 1:** the draft PR (#69) was opened here, not at step 12. The workflow triggers only on pull requests to `main`, so it can't run without one. It stays a draft, so nobody reviews it before every check passes; the gate is unchanged. The clash check was re-run first: no other branches or PRs.
   - **Result:** run [47119587697](https://github.com/martinmclarnon/bookflow/actions/runs/47119587697) passed. bff-inventory: 1 scenario, 4 steps passed; `BUILD SUCCESSFUL in 1m 14s` with a cold cache, job 1 min 27 s. `setup-gradle` validated all four wrapper jars against Gradle's published checksums.
2. **SEC1–SEC4:** write the four security workflow tests (red: no workflow yet). Then write `.github/workflows/ci.yml` with:
   - `permissions: contents: read` at the top, and no job-level `permissions`
   - `on: pull_request` (branches `[main]`) and `push` (branches `[main]`) only
   - every action pinned by SHA, with a comment such as `# v4.2.2`
   - no `secrets.` references
3. **F1, PERF1:** trigger and concurrency tests (red), then `concurrency: { group: ci-${{ github.event.pull_request.number || github.ref }}, cancel-in-progress: ${{ github.event_name == 'pull_request' }} }`. Pushes to `main` are never cancelled, so every merge gets a full result.
4. **F4 (path filters):** unit tests for `.github/scripts/changed-areas.sh` first (red). It reads changed paths on stdin and prints `services=<JSON list>`, `frontend=true|false`.
   - `src/marketing/**` → `services=["src/marketing/bff-blog"]`, `frontend=false`
   - `src/store/frontend/**` → `services=[]`, `frontend=true`
   - `src/store/create-order-command/**` → just that service
   - `.github/**`, or a push to `main` → everything
   - `docs/**` only → `services=[]`, `frontend=false` (the docs job always runs: 0.7 s)
   
   Then the script (green). The `changes` job runs `git diff --name-only <base>...HEAD | changed-areas.sh` and publishes the outputs.
5. **F2, PERF2 (build jobs):**
   - `services`: `if: needs.changes.outputs.services != '[]'`, `strategy.matrix.dir: ${{ fromJSON(needs.changes.outputs.services) }}`, `fail-fast: false`
     - `actions/setup-java` with Temurin 17
     - `gradle/actions/setup-gradle`: per-job dependency cache, and Gradle wrapper validation
     - `./gradlew test execute-bdd-tests` in `${{ matrix.dir }}`
   - `frontend`: `actions/setup-node` with Node 24 (matches `src/store/frontend/Dockerfile`), `cache: npm`, `npm ci && npm run build`
6. **F3, F5 (docs and summary):**
   - `docs`: `fetch-depth: 0`; runs `bash docs/tests/operating-model.test.sh` and `bash .github/tests/ci-workflow.test.sh`. It always runs.
   - `ci-passed`: `needs: [changes, services, frontend, docs]`, `if: always()`. It passes `${{ toJSON(needs) }}` to `.github/scripts/ci-summary.sh`, which fails if any result is `failure` or `cancelled` and prints each failing job by name. `skipped` counts as success. Unit-tested first with fixture JSON.
7. **Mutation proof (F5, Cucumber):** push a temporary commit that breaks one BDD step in bff-inventory. The run must show `services (src/store/bff-inventory)` failed and `ci-passed` failed, naming it. Then drop the commit with `git push --force-with-lease` on this branch only. The run URL is kept as evidence; the commit never reaches `main`. Repeat for PERF1: two quick pushes, the first run cancelled.
   - **Result (F5):** run [47121089889](https://github.com/martinmclarnon/bookflow/actions/runs/47121089889) failed as intended: `expected: <418> but was: <200>`, 1 scenario failed, `BUILD FAILED`. `ci-passed` printed `failed: docs` and `failed: services` (the docs failure was `test_ci_duration_recorded`, still red then). The commit was then dropped from the branch with `--force-with-lease`.
   - **Changed: what `ci-passed` names.** GitHub reports one result per matrix job, so `ci-passed` names the job (`services`), not the leg. The leg is named by its own check on the PR, `services (src/store/bff-inventory)`. The summary script says so.
   - **Changed: PERF1 needed a second attempt.** The first two pushes were seconds apart, and GitHub started a run only for the later one, so there was nothing to cancel. The second attempt waited until the first run was in progress before pushing again. Run [47121696362](https://github.com/martinmclarnon/bookflow/actions/runs/47121696362) was **cancelled** when run [47121756259](https://github.com/martinmclarnon/bookflow/actions/runs/47121756259) started.
8. **F6 (Runtime Truth):** after the green run, take durations from `gh run list --workflow ci.yml --json databaseId,createdAt,updatedAt,conclusion`. Record them in `docs/runtime-truth/slos.md` as the first `dx:ci-duration` values: whole run plus slowest job, compared against the target (p50 under 10 min). Test first: `test_ci_duration_recorded`.
   - **Result:** p50 **2 min 1 s** over the three runs in which every job ran (1 min 58 s, 2 min 1 s, 3 min 7 s), against a target of under 10 minutes. The 3 min 7 s run includes queueing behind the cancelled run; its Gradle build took 1 min 16 s.
9. **Instrumentation (System 4):** documented exception (agreed in the DoR). CI isn't product runtime, and there's no GitHub-to-Grafana path; the source is GitHub's run history. Add the #17 row to the exception register in `docs/runtime-truth/telemetry-standard.md`.
10. **Deployment safety (System 3):** nothing is deployed. Rollback is reverting the merge commit. The workflow has no write token, so it can't change the repo, releases or packages.
11. **Knowledge:**
    - `architectural-decision-records/ADR-0004.md`: CI design (triggers to `main` only, `ci-passed` summary with path filters, matrix, SHA pinning, no third-party filter action)
    - README "Testing" section: how CI runs and how to run the same commands locally
11a. **Found during the work: Gradle's default cache is proprietary.** `setup-gradle` v6 caches with "Enhanced Caching" by default: a closed-source component under Gradle's separate terms of use. Using it would accept those terms for this repo without anyone deciding to. Switched to `cache-provider: basic` (MIT, built on `actions/cache`), test first (`test_dependency_caching` now requires it).
    - Pull request builds only **read** the Gradle cache; only pushes to `main` write it. That is setup-gradle's default, kept because it stops a PR poisoning the cache other builds trust. So **the Gradle cache hit (PERF2) can only be shown after merge**: the first push to `main` writes it, and the next PR reads it. npm's cache hit is already shown (run [47121089889](https://github.com/martinmclarnon/bookflow/actions/runs/47121089889): `Cache hit for: node-cache-Linux-x64-npm-…`).
12. **Refactor and re-check:** shellcheck the new scripts locally (CI enforcement is #67). Run both test suites. Re-run the clash check, rebase onto `origin/main`, then open the draft PR.

## Clash check
- **Epic stories read:** #3 epic and every story in it, in full.
  - #18 (pin and verify the OTel agent): Dockerfiles only.
  - #20 (Dependabot): needs this CI to run on its PRs; it will add `.github/dependabot.yml`, and its "github-actions" ecosystem will update the SHA pins this story adds.
  - #67 (code analysis): adds jobs to `ci.yml` and must feed `ci-passed`.
  - #68 (required checks): makes `ci-passed` required.
- **Other branches and open PRs:** none (`clash-check.sh`, 2026-12-03, exit 0).
- **Overlaps found:**
  - **`ci.yml` and `ci-passed` → #67, semantic:** #67 must add its jobs to `ci-passed`'s `needs`. Noted. The ADR states it, and so does a comment in `ci.yml` beside `needs`. #67's AC already says so; no new comment needed.
  - **`ci-passed` → #68, semantic:** #68 makes this exact check name required. Renaming it later would block every PR. The ADR records the name as a contract.
  - **SHA pins → #20, semantic:** Dependabot keeps them current; the pins need a version comment so its PRs stay readable. Noted.
  - **`fetch-depth: 0` → #64, semantic:** required by #64's comment on this issue. Covered by F3.
  - **Telemetry exception register → hotspot (same lines):** #57 and #64 append there, and many more will. This story appends one row. No branch is in flight, so no clash now. A mitigation (one file per exception) is not built: YAGNI.
  - **`README.md` → #68, #66, #58, #8–#10, different sections:** this story edits only "Testing". Note.
  - **`slos.md` → #46, #48, #50, same row:** this story fills the `dx:ci-duration` row's current value only. #48 (baseline against a commit) should cite these values. Note.
  - **Dependent stories:**
    - #20, #62, #39 depend on CI existing: unblocked by this.
    - #39 also removes tests from the Dockerfiles, which resolves the Gradle version drift above.
- **Re-checked before PR:** 2026-12-03, before opening draft PR #69 at step 1: no other branches or PRs. Again before marking it ready: `main` still at 13e1ef1 (no rebase needed); no other branches; the only open PR is #69.

## Change Safety gates (System 2)
- [ ] **Analysis:** shellcheck and actionlint were **not run**. Neither is installed locally, and Docker (to run their images) wasn't running. CI analysis is #67, which adds both; until then the reviewer should read the two scripts with that in mind. Risk areas: the summary script's handling of `skipped` versus `cancelled`, and the base ref used by the diff for `push` events.
- [ ] **PR slicing:** one PR. The workflow, its tests and its scripts are one unit; the mode fix is needed for the first green run.
- [ ] **Review focus:**
  - Security: no `pull_request_target`, no write token, SHA pins, nothing from the PR is interpolated into `run:` (titles and branch names go through `env:`)
  - Performance: caches hit on the second run
  - Correctness: `ci-passed` can't pass when a job failed or was cancelled

## Engineering decisions

### TDD
- **Decision:** workflow tests and script unit tests are written before the workflow and scripts. Behaviour that only GitHub can show (cancellation, caching, a failing job named) is proven by real runs, including a deliberate failure.
- **Why:** a pipeline that has never been seen to fail hasn't proven it can catch a failure.
- **Example:** `test_gradlew_executable` red on main@13e1ef1 (`src/store/bff-inventory/gradlew is 100644`); run evidence for F5 shows `ci-passed` failing with `failed: services`, and the check `services (src/store/bff-inventory)` failed with `expected: <418> but was: <200>`.

### SRP (Single Responsibility)
- **Decision:** each job does one thing: `changes` decides what to run; `services`, `frontend` and `docs` each test one area; `ci-passed` only reports. The filter logic and the summary logic live in two scripts, not inline YAML.
- **Why:** inline YAML logic can't be unit-tested. #67 will add jobs, and should only need to touch `needs`.
- **Example:** `.github/scripts/changed-areas.sh` (what changed → what runs), `.github/scripts/ci-summary.sh` (job results → pass/fail).

### KISS (Keep It Simple Silly)
- **Decision:**
  - One workflow file.
  - Path filtering by `git diff` in a 20-line script.
  - The services' existing Gradle tasks as they are.
- **Why:** fewer moving parts; the filter rules are readable and tested.
- **Rejected:**
  - A third-party paths-filter action: another supply-chain dependency for what a `git diff` does.
  - One workflow per service: four places to keep `ci-passed` in step.
  - Reusable workflows: nothing reuses them yet.
- **Example:** `printf 'src/marketing/bff-blog/README.md\n' | .github/scripts/changed-areas.sh` prints `services=["src/marketing/bff-blog"]` and `frontend=false`.

### YAGNI (You Are Not Going To Need It)
- **Decision:** not built:
  - code analysis (#67)
  - required checks (#68)
  - Docker image builds and pushes to GHCR (no deployment story yet)
  - a Grafana export of CI metrics
  - JUnit report publishing
  - a build matrix of JDK versions
- **Why:** no AC asks for them; each has its own story or none.
- **Example:** `ci.yml` contains no `docker build`, and no `permissions: packages: write`.

### O11y (observability)
- **Decision:** documented exception, agreed by the PO at the DoR gate. No OpenTelemetry signals or dashboard: CI is not product runtime, and there's no GitHub-to-Grafana data path.
  - **SLI:** `dx:ci-duration`, taken from GitHub run history.
  - **SLO:** p50 under 10 minutes.
  - **Pass/fail rate:** visible per run.
  - **Failures:** the `ci-passed` log names the failing job.
  - A Grafana panel follows only if a data path is built (not planned).
- **Why:** inventing a telemetry path for CI would be speculative; the SLI can be measured from data that already exists.
- **Example:** `gh run list --workflow ci.yml --json databaseId,createdAt,updatedAt,conclusion`, giving the values in the `dx:ci-duration` row of `docs/runtime-truth/slos.md`. Register row: `2026-12-03 | #17 CI | OTel signals and dashboard | CI isn't product runtime; SLI from GitHub run history | Product Owner, 2026-12-03`.

### Secure
- **Decision:** threats and controls:
  - **Fork PR running with a write token or secrets:** use `pull_request`, never `pull_request_target`, and a read-only token (SEC1, SEC2).
  - **A moved or hijacked action tag:** SHA pins (SEC3).
  - **A tampered Gradle wrapper jar:** `setup-gradle` validates the wrapper checksums.
  - **Secret leakage:** no secrets used (SEC4).
  - **Script injection from PR titles or branch names:** never interpolate `github.event.*` text into `run:`.
- **Why:** CI runs code from anyone who opens a PR on a public repository; it must have nothing worth stealing and no power to write.
- **Example:** `test_no_pull_request_target` greps `ci.yml` for `pull_request_target` and fails if found; `test_actions_pinned_to_sha` fails on `uses: actions/checkout@v4`.

### Scalable
- **Decision:** matrix jobs run in parallel, so adding a service adds a matrix entry, not wall-clock time. Path filters keep unrelated PRs cheap. Concurrency stops piles of stale runs.
- **Why:** more services and Dependabot PRs (#20) will raise CI volume.
- **Example:** a new service is one line in `changed-areas.sh`'s service list, plus its unit test.

### Performant
- **Decision:**
  - Target: p50 under 10 minutes (E3).
  - Dependency caches for Gradle (per job) and npm.
  - Cancel superseded runs.
  - The docs job always runs (0.7 s), so it isn't worth filtering.
- **Why:** slow CI delays every story's Done.
- **Example:** baseline local frontend 40 s. First CI values are recorded in `slos.md`; first CI p50 2 min 1 s (target under 10 min). npm cache hit logged on the second run; Gradle cache hit expected on the first PR after `main` writes the cache.

### NFRs (non-functional requirements)
- **Availability:** depends on GitHub Actions. If Actions is down, PRs wait. Accepted: no self-hosted runner.
- **Recoverability:** the workflow is in git; revert to restore. CI holds no state beyond caches, which rebuild themselves. Not part of the product's RTO/RPO.
- **Maintainability:**
  - one workflow, two tested scripts, and an ADR explaining the shape
  - Dependabot (#20) keeps the pins current
- **Compatibility:** JDK 17 (matches the Dockerfiles' runtime). Node 24 (matches the frontend Dockerfile).
- **Cost:** free on public repositories.
- **Example:** reverting `ci.yml` removes all checks. #68 must then also drop the required check, or every PR blocks. Recorded in ADR-0004.

## Scope

### In scope
- **`.github/workflows/ci.yml`:** jobs `changes`, `services` (matrix), `frontend`, `docs`, `ci-passed`.
- **`.github/scripts/changed-areas.sh` and `.github/scripts/ci-summary.sh`,** each with unit tests in `.github/tests/ci-workflow.test.sh`.
- **File mode `100755`** on the four `gradlew` files.
- **`architectural-decision-records/ADR-0004.md`** (CI design); README "Testing" section.
- **`docs/runtime-truth/slos.md`:** first `dx:ci-duration` values.
- **`docs/runtime-truth/telemetry-standard.md`:** the #17 exception row.
- **`docs/tests/operating-model.test.sh`:** `test_ci_duration_recorded`.
- **This plan.**

### Not in scope
- **Code analysis** (CodeQL, detekt, ESLint, hadolint, shellcheck, actionlint): #67.
- **Making `ci-passed` a required check:** #68.
- **Dependabot:** #20.
- **Moving tests out of Docker builds,** and the Gradle 8.0 image versus wrapper drift: #39.
- **Journey tests in CI:** #52.
- **Image builds, GHCR pushes, deployment:** BookFlow isn't deployed. No story yet.
- **Fixing board automations** that set Done on close: a project setting the user changes in the UI.

## Environment data

No data requirement. The services' BDD tests use in-memory fixtures and the Cucumber feature files already in each `src/test/resources/features`. No Kafka, Mongo or Postgres is needed to run them (confirmed by the local baseline, which ran without the Compose stack). The frontend build needs only `package-lock.json`.

| Environment | Data needed | Source (seed, fixture, generated, backup) | Concrete example |
|---|---|---|---|
| Local developer stack | none beyond the repo | fixtures in the repo | `src/store/bff-inventory/src/test/resources/features/*.feature` |
| CI | none beyond the repo; dependency caches | fixtures; caches rebuilt on miss | Gradle cache key per job from `setup-gradle` |
| Reference / production | not applicable | CI doesn't touch the reference stack | n/a |

## Definition of Done evidence

| AC | Test | Result | Evidence |
|---|---|---|---|
| SEC1–SEC4 | `ci-workflow.test.sh` security tests | pass | Each test mutation-checked against an insecure workflow (write token, job permissions, `pull_request_target`, tag pin, pin without version, secret, PR title in `run:`): all caught. No secrets: none referenced. |
| PERF1 | `test_concurrency_cancels_superseded` + cancelled run | pass | Run [47121696362](https://github.com/martinmclarnon/bookflow/actions/runs/47121696362) cancelled by [47121756259](https://github.com/martinmclarnon/bookflow/actions/runs/47121756259) |
| PERF2 | `test_dependency_caching` + cache-hit run | pass | npm hit in [47121089889](https://github.com/martinmclarnon/bookflow/actions/runs/47121089889). Gradle: confirmed after merge. Run [47123507104](https://github.com/martinmclarnon/bookflow/actions/runs/47123507104) on `main` wrote the cache, and its rerun of create-order-command restored it (`Basic caching restored from cache key: setup-java-Linux-x64-gradle-…`), building in 50 s against about 1 min 15 s cold. |
| F1–F3 | workflow tests + green run | pass | [47120605751](https://github.com/martinmclarnon/bookflow/actions/runs/47120605751): `changes`, four `services` legs, `frontend`, `docs`, `ci-passed` all passed |
| F4 | `changed-areas.sh` unit tests | pass | 9 cases, including marketing-only and a look-alike path. A real marketing-only PR is **to confirm after merge** (this PR changes `.github/`, which runs everything by design). |
| F5 | `ci-summary.sh` unit tests + deliberate-failure run | pass | 7 cases; run [47121089889](https://github.com/martinmclarnon/bookflow/actions/runs/47121089889) |
| F6 | `test_ci_duration_recorded` | pass | `docs/runtime-truth/slos.md`: p50 2 min 1 s |
| Done | `ci-gate.sh`: every check on the PR passed | pass | Run [47122597187](https://github.com/martinmclarnon/bookflow/actions/runs/47122597187): all nine checks passed. PR #69 marked ready for review and #17 moved to Done, 2026-12-03. Rebase-merged by the maintainer. |

Not written test-first: `test_adr_0004` was added after ADR-0004 existed, so it was never red. It guards the ADR's contracts from here on.

## After merge

- **First run on `main` failed for an infrastructure reason, then passed.**
  - Run [47123507104](https://github.com/martinmclarnon/bookflow/actions/runs/47123507104), triggered by the merge of PR #69: `services (src/store/create-order-command)` failed because Maven Central answered `429 Too Many Requests` while Gradle resolved `kotlin-gradle-plugin:1.8.22`.
  - Nothing in the code had changed since the passing PR run. The cache was empty, so every leg downloaded everything from Maven Central at once.
  - The failed job was rerun and passed using the cache the other legs had just saved; the run then concluded success.
  - **Risk to watch:** cold-cache builds can be rate-limited. The cache makes this rarer, but doesn't remove it.
- **One shared Gradle cache entry.** The basic provider keys the cache on the build files only (`setup-java-Linux-x64-gradle-<hash>`, 158 MB). All four services share one entry, saved by whichever leg finishes first, so a service whose dependencies differ may still download some of them. To be measured on the next PR that touches a service, before anything is changed (YAGNI).

## Knowledge updates (System 5)
- **ADR-0004:** CI design. The `ci-passed` name is a contract with #68. Every analysis job from #67 joins `needs`.
- **README "Testing":** CI is described, and the same commands are given for running locally.
- **`slos.md`:** first `dx:ci-duration` values, with their source.
- **Telemetry exception register:** #17 row.
- **C4 (`docs/architecture/c4.md`):** no change. CI isn't part of the product's containers or context. The deployment view arrives with a deployment story.

## Raising capability
- **Pair:** whoever picks up #67, on how to add a job to `ci-passed`'s `needs` and to the workflow tests, so analysis lands without breaking the summary contract.
- **Share afterwards:**
  - The `gradlew` mode defect: why `./gradlew` worked inside Docker (`gradle` image, not the wrapper) but not on a clean checkout.
  - The `ci-passed` pattern for path filters with required checks.

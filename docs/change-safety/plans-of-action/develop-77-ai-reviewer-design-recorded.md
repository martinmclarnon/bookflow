# Plan of action: #77 S11.1 The AI reviewer's design is recorded before it is built

Story: [#77](https://github.com/martinmclarnon/bookflow/issues/77) · Epic: [#76](https://github.com/martinmclarnon/bookflow/issues/76) E11 AI-assisted Change Safety · Branch: `develop/77-ai-reviewer-design-recorded` · Command: `/develop`

## Task brief

**Why.** E11 puts an AI reviewer into CI. The operating model says no capability, AI included, is built before its design and guardrails are written down. This story writes them down first, so that #78 (test set), #79 (the reviewer) and #80 (its telemetry) are built against agreed rules, not invented as they go. The ADR's job is to answer three questions anyone can check: **what may the AI do, what may it see, and how is it switched off?**

**What changes.**
- A new ADR, `architectural-decision-records/ADR-0005.md`, records the decision and the options rejected.
- `docs/architecture/c4.md` records the Claude API as an external system CI will call (from #79).
- The telemetry exception register records this docs-only story.
- Docs tests prove each of the above says what it must.

**What doesn't change.** No workflow, script, secret or repository variable is added. Nothing calls the Claude API. CI behaviour is identical before and after.

**Context it creates.** Every later E11 story cites ADR-0005 as its Knowledge Persistence input, and its fitness functions become tests those stories must keep passing.

## Definition of Ready gate

| DoR item | | Detail |
|---|---|---|
| Knowledge Persistence consulted | ✅ | [ADR-0004](../../../architectural-decision-records/ADR-0004.md), [code-review-checklist.md](../code-review-checklist.md), [analysis-rules.md](../analysis-rules.md), `.github/tests/ci-workflow.test.sh`, [c4.md](../../architecture/c4.md) |
| Runtime Truth consulted | ⚠️ exception | Bootstrapping: the reviewer doesn't exist, so there is no baseline. Its SLIs are defined in #80. Agreed by the Product Owner, 2026-12-03. |
| Context of change confirmed | ✅ | Documentation only; decides guardrails for #78–#80. |
| Market rationale | ⚠️ exception | Epic #76. Market brief not written yet (#60). |
| Problem and persona | ✅ | Tech Lead: needs the AI's permissions, data and off switch decided before it is built. |
| Outcome and measure | ✅ | Docs tests prove the ADR states every guardrail. |
| Acceptance criteria provable | ✅ | K1–K3 → docs tests below. |
| Observability | ⚠️ exception | Docs only; nothing runs or emits. Recorded in the exception register. Agreed by the Product Owner, 2026-12-03. |
| Recovery | ✅ | Revert the PR. No effect on backup, restore, RTO or RPO. |
| Knowledge | ✅ | ADR-0005; c4.md; this plan. |
| User experience proof | ✅ | Not applicable: no user journey changes. |
| Platform impact | ⚠️ exception | Claude API becomes a CI dependency from #79. Platform record not written yet (#61). |
| Dependencies and fit | ✅ | None to start; one ADR, two doc edits, tests. |
| Out of scope | ✅ | Listed below. |

**Product Owner decisions, 2026-12-03:** model `claude-opus-5-5`; off switch `AI_REVIEW_ENABLED`; Runtime Truth bootstrapping exception agreed.

## Acceptance criteria → tests

All in `docs/tests/operating-model.test.sh`, anchored to the line that states each rule (the #70 lesson: loose patterns can be satisfied by unrelated text).

| AC | Test | Proves |
|---|---|---|
| K1 | `test_adr_0005_decision` | ADR-0005 has Context, Options considered, Decision, Consequences, Fitness functions; names `claude-opus-5-5` with explicit effort; the rerun rule for model, prompt or effort changes; #78 |
| K1 | `test_adr_0005_shadow_mode` | Output to the job summary only; never a required check; never blocks a merge |
| K1 | `test_adr_0005_off_switch` | `AI_REVIEW_ENABLED`, runs only when exactly `true` |
| K1 | `test_adr_0005_data_boundary` | Only the diff and `docs/` are sent; no secrets or environment values; forks and Dependabot skipped; `contents: read`; `pull_request`, never `pull_request_target` |
| K1 | `test_adr_0005_refusals` | Refusal or failure reported as "no review"; no fallback to a model that hasn't passed the test set |
| K2 | `test_adr_0005_linked` | `c4.md` and ADR-0004 link ADR-0005 |
| K3 | `test_c4_records_claude_api` | c4.md names the Claude API as an external system used by CI, ADR-0005, and #59 |
| — | `test_77_exception_recorded` | Exception register row for #77 |

## Plan of action

1. **Commit this plan on its own** (`docs: plan of action for #77`).
2. **Red:** add the tests above and run them: every one fails because ADR-0005 and the c4.md entry don't exist. Commit (`test: ADR-0005 guardrails, C4 entry, #77 exception (#77, red)`).
3. **Green:** write ADR-0005, the c4.md entry and the exception register row. Run the suite until it passes. Commit (`docs: ADR-0005 AI reviewer design, C4 entry, #77 telemetry exception (#77, green)`).
4. **Refactor:** tighten wording; run `bash docs/tests/operating-model.test.sh` and `bash .github/tests/ci-workflow.test.sh`. Both must pass.
5. **Review** the ADR against the [code review checklist](../code-review-checklist.md) and fix findings test-first. A second-model review (as on #70) is offered to the Product Owner rather than run by default.
6. Rerun the clash check, rebase on `origin/main`, open a **draft** PR to `main`, and mark it ready only when every CI check passes.
7. Complete *Definition of Done evidence* below, citing the PR number.

## Engineering decisions

### TDD
- **Decision:** docs tests first, one per guardrail, so a later edit that weakens a guardrail fails CI.
- **Why:** the ADR is a contract for three later stories; its rules must be enforced, not just written.
- **Example:** `test_adr_0005_off_switch` fails first because `ADR-0005.md` doesn't exist; it later fails if someone changes "only when it is exactly `true`" to "unless set to `false`".

### SRP (Single Responsibility)
- **Decision:** ADR-0005 holds the AI reviewer's design only. CI design stays in ADR-0004, which is not edited. The C4 entry records structure only, not rationale.
- **Why:** one reason to change each: ADR-0005 changes if the AI design changes; ADR-0004 if CI changes.
- **Example:** the data boundary is stated in ADR-0005 and only cross-referenced from c4.md.

### KISS (Keep It Simple Silly)
- **Decision:** a single ADR with an options table, as in ADR-0004. No separate model card, policy file or AI register yet.
- **Why:** one reviewer, one model; one document answers every question.
- **Example:** rejected: a `docs/ai/` folder with a policy, model card and register. Worth it once there are several AI capabilities, not now.

### YAGNI (You Are Not Going To Need It)
- **Decision:** no workflow, secret, repository variable or prompt is created here.
- **Why:** #79 builds the reviewer; creating `AI_REVIEW_ENABLED` now would be configuration with nothing to configure.
- **Example:** the ADR *names* `AI_REVIEW_ENABLED`; #79 creates it.

### O11y (observability)
- **Decision:** none emitted: documentation only. Documented exception recorded in the register. The ADR states that #80 will add GenAI spans, cost and acceptance SLIs, and that **prompt and response content is never recorded**.
- **Why:** nothing runs. The no-content rule is decided now because it shapes #79's design.
- **Example:** register row: `| 2026-12-03 | #77 AI reviewer design (ADR-0005) | All signals | Documentation only; nothing runs or emits | Product Owner, 2026-12-03 (DoR gate) |`.

### Secure
- **Decision:** the ADR fixes the security guardrails before any code exists:
  - read-only token (`contents: read`), keeping ADR-0004's contract and `ci-workflow.test.sh` passing
  - `pull_request` only, never `pull_request_target`; fork and Dependabot PRs skipped, as they get no secrets
  - data boundary: the diff and `docs/` only; never secrets, environment values or CI logs
  - the model's output is advice text in a summary; it is never executed and grants no approval
  - prompt injection in a PR diff is treated as expected: the reviewer has no tools, no write access and no secrets beyond its own API key, so the worst outcome is misleading advice a person reads
- **Why:** BookFlow is public, so anyone can open a PR whose diff the reviewer reads.
- **Example:** `test_adr_0005_data_boundary` asserts the "never `pull_request_target`" line.

### Scalable
- **Decision:** the ADR sets a per-review size limit (diff above it: reviewed in part, and the summary says so) and a time limit, both with values decided in #79.
- **Why:** an unbounded diff means unbounded cost and time.
- **Example:** ADR line: "A diff larger than the limit is reviewed only in part, and the summary says which files were skipped."

### Performant
- **Decision:** the reviewer runs in parallel with the other CI jobs and outside `ci-passed`, so it adds no time to the gate. Target set in #79 against the `dx:ci-duration` baseline.
- **Why:** shadow mode must not slow the path to merge.
- **Example:** ADR: "the reviewer job is not in `ci-passed`'s `needs`." This is an explicit exception to ADR-0004's "every job is in `ci-passed`" contract, and the ADR says so.

### NFRs (non-functional requirements)
- **Decision:**
  - availability: a Claude API outage or refusal means "no review", never a failed or blocked PR
  - recoverability: unset `AI_REVIEW_ENABLED` to stop at once; revert to remove
  - cost: recorded per review by #80; model choice revisited only with test-set evidence
  - vendor exit: the ADR records that the reviewer depends on one provider, and that the test set (#78) is how any replacement model would be qualified
- **Why:** an advisory tool must never reduce delivery availability.
- **Example:** ADR Consequences: "If the Claude API is down, PRs merge exactly as they do today."

## Scope

### In scope
- `architectural-decision-records/ADR-0005.md`: the decision, the options table (comment-posting reviewer; required check; cheaper model; no AI), consequences, fitness functions.
- `docs/architecture/c4.md`: one row or note naming the Claude API as an external system CI calls, linking ADR-0005 and #59.
- `architectural-decision-records/ADR-0004.md`: one *Consequences* line linking ADR-0005, which records the reviewer's exception to the `ci-passed` contract.
- `docs/runtime-truth/telemetry-standard.md`: exception register row for #77.
- `docs/tests/operating-model.test.sh`: the tests above.
- `docs/requirements/glossary.md`: "shadow mode" defined as advice only, never blocking or approving.

### Not in scope
- The reviewer workflow, prompt, secret and `AI_REVIEW_ENABLED` variable: #79.
- The labelled test set and thresholds: #78.
- Telemetry, SLIs and dashboard: #80.
- Updating the PlantUML diagrams themselves: #59 reconciles the C4 model with the running system.
- A platform transparency record for the Claude API: #61.

## Environment data

No data requirement: documentation and docs tests only. Nothing calls the Claude API.

## Change Safety gates
- Docs tests and `ci-workflow.test.sh` pass locally and in CI.
- `ci-passed` green on the draft PR before it is marked ready.
- Second-model review findings fixed or answered in the PR.
- Reviewed against the [code review checklist](../code-review-checklist.md).

## Clash check
- **Epic stories read:** #78 (test set; will cite ADR-0005's rerun rule), #79 (reviewer; must meet every ADR-0005 guardrail, adds the `ci.yml` job), #80 (telemetry; must keep the no-content rule), #81 (card masking; no overlap).
- **Other branches and open PRs:**
  - `develop/70-vulnerabilities-reported-privately` (in flight, no PR yet) changes `docs/README.md`, `docs/runtime-truth/telemetry-standard.md` and `docs/tests/operating-model.test.sh`.
  - `develop/17-ci-builds-and-tests-the-platform-on-prs`: stale, its PR #69 is merged.
- **Overlaps found:**
  - Exception register, last row → #70 → **same lines** (both append) → **proceed, then rebase** after #70 merges, keeping both rows (Product Owner, 2026-12-03).
  - `operating-model.test.sh`, end of the test list and runner list → #70 → **same lines** (both append) → same action.
  - `docs/README.md` → #70 → no longer touched: K2 was refined to link from `c4.md` and ADR-0004.
  - `c4.md` → #59 → **semantic**: #59 will redraw the diagrams; this story adds a note only, and #59 must include the Claude API. **Comment posted on #59** (Product Owner approved, 2026-12-03).
  - ADR-0004's "every job is in `ci-passed`'s `needs`" contract → #79 → **semantic**: ADR-0005 records the reviewer as the one exception; #79's `ci-workflow.test.sh` change must allow exactly that job.
- **Re-checked before PR:** 2026-12-03. Unchanged: #70's branch still has no PR and appends to the same register row and test list, so this PR is rebased after #70 merges and before it is marked ready. ADR-0004 is also named by #68 and #73 (future stories): the one-line *Consequences* addition records the reviewer's exception to the `ci-passed` contract, which #68 (making `ci-passed` required) must keep.

## Product Owner decisions at the plan gate (2026-12-03)
1. **Sequencing with #70:** work proceeds now on this branch. Before the PR is marked ready, it is rebased onto `main` after #70 merges, and the append conflicts in the exception register and the docs test file are resolved by keeping both entries.
2. **K2 refined:** ADR-0005 is linked from `docs/architecture/c4.md` (K3) and from ADR-0004's *Consequences*, not from `docs/README.md`, which maps folders, not individual ADRs. The story's K2 is updated to match.
3. **#59 comment posted:** its C4 redraw must include the Claude API as an external system CI calls.

## Definition of Done evidence

| AC | Test | Result | Evidence |
|---|---|---|---|
| K1 | `test_adr_0005_decision`, `_shadow_mode`, `_off_switch`, `_data_boundary`, `_refusals` | Pass | PR #82: red commit fails them, green commit passes; CI `docs` job green |
| K2 | `test_adr_0005_linked` | Pass | PR #82, CI `docs` job |
| K3 | `test_c4_records_claude_api` | Pass | PR #82, CI `docs` job |
| Exception | `test_77_exception_recorded` | Pass | PR #82, CI `docs` job |

**Still to do before Done:** rebase onto `main` after #70 merges, rerun CI, then mark PR #82 ready for review. `ci-workflow.test.sh` is unchanged and passes.

## Knowledge updates
- **ADR:** ADR-0005 (new).
- **C4:** note in `c4.md`; diagrams via #59.
- **Exception register:** #77 row.
- **Platform record:** deferred to #61, noted in ADR-0005.
- **Glossary:** add "shadow mode" to `docs/requirements/glossary.md`.

## Raising capability
- Pair with whoever picks up #79: walk through each ADR guardrail and the test that enforces it, so the reviewer is built to the contract rather than discovering it in review.
- Share afterwards: a short note on "AI capabilities go through the same five systems", using this ADR as the worked example. It is also the demo opening for E11.

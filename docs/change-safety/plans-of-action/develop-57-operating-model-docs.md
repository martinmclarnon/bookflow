# Plan of action: #57 The operating model is documented in the repo

| | |
|---|---|
| Issue | [#57 S10.1](https://github.com/martinmclarnon/bookflow/issues/57), epic [#45 E10 Knowledge Persistence foundation](https://github.com/martinmclarnon/bookflow/issues/45) |
| Aspect | Develop (new documentation) |
| Branch | `develop/57-operating-model-docs`, from `main` at `1fee6af` |
| Date | 2026-12-03 |
| Systems touched | 5 Knowledge Persistence (primary). Defines 1 Flow Control and 2 Change Safety. Records the current position of 3 Deployment & Recovery and 4 Runtime Truth. |

## Task brief

**Why this change is being made.** The team's operating model sets non-negotiable rules for how work enters development and how change is proved safe. Those rules exist only in a conversation. If it isn't written in the repo, it isn't known, and no later story can be checked against a Definition of Ready that nobody can read.

**What changes.** A `docs/` Knowledge Persistence tree is added, scaffolded from the product-centric-sdlc templates and tailored to BookFlow. The Definition of Ready, Definition of Done, code review checklist, plan-of-action format, telemetry standard, SLO register, release policy and recovery plan are written to the team's rules. ADR-0003 records the decision to adopt the model.

**What doesn't change.** No service code, configuration, Dockerfile, compose or Tilt resource changes. Existing root documents (README, EVENT_MAP, PEDAGOGICAL_SMELLS, events/, ADRs, C4) stay where they are; `docs/README.md` maps to them.

**The context this change creates.** After merge, every story is checked against `docs/flow-control/definition-of-ready.md`. All existing stories fail it (labelled `dor:incomplete`) until the Runtime Truth baseline (#43) and recovery work (#44) give them something to cite. That is intended: it makes the gap visible.

## Definition of Ready gate

| DoR item | Result | Note |
|---|---|---|
| Knowledge Persistence consulted | ✅ | Skill templates, ADR-0001, ADR-0002, PEDAGOGICAL_SMELLS, EVENT_MAP, C4 puml, README |
| Runtime Truth consulted | ⚠️ exception | Docs-only change; no runtime behaviour affected, so no SLI applies. Proposed here; approved when this PR is approved |
| Context of change confirmed | ✅ | See brief |
| Market rationale | ✅ | Epic #45 |
| Problem and persona | ✅ | Team member needing written, shared rules |
| Acceptance criteria provable by test | ✅ | AC1–AC5 below, each with a check in `docs/tests/operating-model.test.sh` |
| Observability criteria | ⚠️ exception | Docs only; nothing emits telemetry. Recorded in the telemetry standard's exception register; approved when this PR is approved |
| Recovery criteria | ✅ | Revert the merge commit |
| Knowledge criteria | ✅ | ADR-0003, this plan |
| Platform impact | ✅ | None |
| Designs / accessibility | n/a | No UI |
| Dependencies | ✅ | None |
| Out of scope | ✅ | See Scope |

## Acceptance criteria → tests

Tests are written first, as shell checks against the documents, and fail on `main`.

| AC | Given / When / Then | Test (in `docs/tests/operating-model.test.sh`) |
|---|---|---|
| AC1 | Given `docs/`, When read, Then the Knowledge Persistence structure exists and is mapped to BookFlow's real locations | `test_structure`, `test_readme_maps_existing_docs` |
| AC2 | Given the DoR, When read, Then it requires Knowledge Persistence and Runtime Truth references, context of change, observability, recovery and knowledge criteria, and documented exceptions | `test_dor` |
| AC3 | Given the DoD and review checklist, When read, Then they require a committed plan, tests, OpenTelemetry, SLO/SLA/SLI reasoning and committed dashboard JSON | `test_dod`, `test_review_checklist` |
| AC4 | Given the recovery plan, When read, Then RTO and RPO ≤ 60 minutes is a KPI and the current position is recorded | `test_recovery_plan` |
| AC5 | Given the change, When committed, Then ADR-0003 and this plan are included | `test_adr_0003`, `test_plan_present` |
| AC6 | Given the plan-of-action README, When read, Then it requires a task brief, plan of action, engineering decisions (TDD, SRP, KISS, YAGNI, O11y, Secure, Scalable, Performant, NFRs) with concrete examples, scope in and out, environment data, and states when a story moves to In Progress and Done | `test_plan_format_documented`; `test_plan_present` checks this plan follows it |

## Plan of action (test-first)

1. **Red.** Write `docs/tests/operating-model.test.sh` and run it against the untailored scaffold. Expect failures for AC2–AC5.
2. **Green, one AC at a time.**
   1. `docs/README.md`: map folders to systems, owners, and existing root documents.
   2. `operating-model/principles.md`: add the BookFlow invariants.
   3. `flow-control/definition-of-ready.md`: the team's DoR.
   4. `change-safety/definition-of-done.md`, `code-review-checklist.md`, `plans-of-action/README.md`.
   5. `runtime-truth/telemetry-standard.md` and `slos.md`: the OpenTelemetry invariant, the exception register, the proposed SLI catalogue.
   6. `deployment-recovery/recovery-plan.md` and `release-policy.md`: the KPI, today's position, GHCR and the private backups repository, the blue/green exception for the local reference stack.
   7. `architecture/c4.md`: point to the existing diagram and record known drift. Move the ADR template to `architectural-decision-records/`, where BookFlow's ADRs live, so there is one ADR location.
   8. ADR-0003.
   9. Mark scaffolded files not yet tailored with a status line, so nobody mistakes a placeholder for policy.
   10. Root README links to `docs/`.
   11. Added after review (AC6): the plan-of-action README lists the engineering-decision sections, scope, environment data and the board-status rule; this plan is brought to that format.
3. **Refactor.** Remove duplication between DoR, DoD and the review checklist. Each rule lives in one file and the others link to it.
4. Run the test. All checks pass. Record the output below.

## Change Safety gates

- Test script passes locally (no CI yet: #17).
- Every markdown link added resolves to a file in the repo.
- PR reviewed against the review checklist this change introduces.

## Engineering decisions

### TDD
- **Decision:** a shell test per acceptance criterion, written before the documents and run against the untailored scaffold first.
- **Why:** documentation is the product of this story, so its rules are what the tests prove; red-first shows each test can fail.
- **Example:** `test_dor` failed on the scaffold because `definition-of-ready.md` lacked "Runtime Truth" and "RTO"; it passes after tailoring, and fails again if "RTO" is removed (mutation check recorded below).

### SRP (Single Responsibility)
- **Decision:** each rule lives in one document; others link to it instead of restating it.
- **Why:** a rule stated in two places drifts.
- **Example:** exceptions are defined once in `definition-of-ready.md#exceptions`; the DoD, review checklist and telemetry standard link there.

### KISS (Keep It Simple Silly)
- **Decision:** plain markdown and a bash test with `grep`; no docs site, linter or test framework.
- **Why:** it runs anywhere the repo is cloned, with no install, and CI can call it unchanged.
- **Example:** `bash docs/tests/operating-model.test.sh` is the whole test command.

### YAGNI (You Are Not Going To Need It)
- **Decision:** files that this story doesn't need to tailor stay as templates, marked *Status: not yet tailored*.
- **Why:** filling them now would be guesses, not decisions.
- **Example:** `flow-control/flow-policy.md` keeps `<n>` for WIP limits until the team sets them at refinement.

### O11y (observability)
- **Decision:** documented exception; no spans, metrics, logs or dashboard.
- **Why:** documentation only; nothing runs or emits.
- **Example:** the exception register row in `runtime-truth/telemetry-standard.md` dated 2026-12-03.

### Secure
- **Decision:** no secrets, credentials or personal data in any document; the backups key is stated to live outside both repositories.
- **Why:** these documents are readable by anyone with repo access.
- **Example:** `recovery-plan.md` names the private backups repository by purpose and says the key is never stored in either repository.

### Scalable
- **Decision:** one folder per system with an owner, so documents grow without a central bottleneck.
- **Why:** later stories each add their own ADR, plan and runbook.
- **Example:** the map in `docs/README.md` names the accountable owner for each folder.

### Performant
- **Decision:** not applicable to runtime; the test runs in under a second.
- **Why:** nothing runs in production.
- **Example:** measured 0.41 s for the full test run (`/usr/bin/time -p`, 2026-12-03).

### NFRs (non-functional requirements)
- **Decision:** recoverability by reverting the merge commit; maintainability through relative links that are tested.
- **Why:** a broken link in a policy document silently removes a rule.
- **Example:** `test_links_resolve` fails on `definition-of-ready.md -> ../market/nope.md`.

## Scope

### In scope
- The `docs/` tree with the DoR, DoD, review checklist, plan format, telemetry standard, SLOs, release policy and recovery plan tailored. Example: `docs/flow-control/definition-of-ready.md` requires a cited baseline before work starts.
- ADR-0003. Example: `architectural-decision-records/ADR-0003.md`.
- The test. Example: `docs/tests/operating-model.test.sh`.

### Not in scope
- Market brief, personas, roles, platform record, flow-policy values: decided by their owners ([#60](https://github.com/martinmclarnon/bookflow/issues/60), [#61](https://github.com/martinmclarnon/bookflow/issues/61), refinement).
- ADRs for existing decisions ([#58](https://github.com/martinmclarnon/bookflow/issues/58)); fixing C4 drift ([#59](https://github.com/martinmclarnon/bookflow/issues/59)).
- CI to run the test and enforce plan presence ([#17](https://github.com/martinmclarnon/bookflow/issues/17)).
- GitHub issue templates.
- Bringing existing stories up to the DoR: done on the issues, not in this change.

## Environment data

No data requirement: the change is documentation and a test that reads files in the repository. No environment needs seed data, fixtures or backups.

## Definition of Done evidence

| AC | Test | Result | Evidence |
|---|---|---|---|
| AC1 | `test_structure`, `test_readme_maps_existing_docs` | ✅ pass | Red on scaffold (missing structure), green after step 2.1 |
| AC2 | `test_dor` | ✅ pass | Red before tailoring; mutation check (removing "RTO") turns it red |
| AC3 | `test_dod`, `test_review_checklist` | ✅ pass | Red before tailoring |
| AC4 | `test_recovery_plan` | ✅ pass | Red before tailoring |
| AC5 | `test_adr_0003`, `test_plan_present` | ✅ pass | ADR-0003 added; plan committed first (PR #63; on `main` as `01fa229`). Reference corrected by #64: the original hash was lost when PR #63 was rebase-merged |
| AC6 | `test_plan_format_documented`, `test_plan_present` | ✅ pass | Red before the README and this plan were updated (2 failures), green after |

Additional gate: `test_links_resolve` passes; a deliberately broken link turns it red.

Run: `bash docs/tests/operating-model.test.sh` → `PASS: all tests` (2026-12-03, local; no CI until #17).

**Board status: Done as a documented exception.** The rule is that a story moves to Done only when every CI check on its pull request has passed. PR #63 had no CI checks, because CI doesn't exist yet (#17). #57 was moved to Done as a documented exception on 2026-12-03, agreed by the Product Owner: the change is documentation and a docs test only, the tests pass on `main`, and PR #63 was approved and merged. Recorded on the issue ([comment](https://github.com/martinmclarnon/bookflow/issues/57#issuecomment-7379724910)) and here by #64. Once #17 lands, the docs tests run in CI on every PR and this exception isn't needed again.

**Limits of these tests.** They prove each document *states* the required rules (by checking for required terms and working links). They don't prove the rules are followed; that is the job of refinement, review and, later, CI checks (#62 and the plan-presence check named in ADR-0003).

## Knowledge updates (System 5)

- ADR-0003: adopt the five-system operating model.
- `docs/` tree, as above.
- Root README links to `docs/`.

## Raising capability

- Pair with whoever runs the next refinement session: walk one story through the new DoR end to end, so the gate is practised, not just read.
- Share afterwards: a short note to the team on how to cite a Runtime Truth baseline once #48 delivers one.

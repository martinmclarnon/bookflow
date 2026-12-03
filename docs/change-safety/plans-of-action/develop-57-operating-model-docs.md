# Plan of action: #57 The operating model is documented in the repo

| | |
|---|---|
| Issue | [#57 S10.1](https://github.com/martinmclarnon/bookflow/issues/57), epic [#45 E10 Knowledge Persistence foundation](https://github.com/martinmclarnon/bookflow/issues/45) |
| Aspect | Develop (new documentation) |
| Branch | `develop/57-operating-model-docs`, from `main` at `1fee6af` |
| Date | 2026-12-03 |
| Systems touched | 5 Knowledge Persistence (primary). Defines 1 Flow Control and 2 Change Safety. Records the current position of 3 Deployment & Recovery and 4 Runtime Truth. |

## Brief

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
| Out of scope | ✅ | See below |

## Acceptance criteria → tests

Tests are written first, as shell checks against the documents, and fail on `main`.

| AC | Given / When / Then | Test (in `docs/tests/operating-model.test.sh`) |
|---|---|---|
| AC1 | Given `docs/`, When read, Then the Knowledge Persistence structure exists and is mapped to BookFlow's real locations | `test_structure`, `test_readme_maps_existing_docs` |
| AC2 | Given the DoR, When read, Then it requires Knowledge Persistence and Runtime Truth references, context of change, observability, recovery and knowledge criteria, and documented exceptions | `test_dor` |
| AC3 | Given the DoD and review checklist, When read, Then they require a committed plan, tests, OpenTelemetry, SLO/SLA/SLI reasoning and committed dashboard JSON | `test_dod`, `test_review_checklist` |
| AC4 | Given the recovery plan, When read, Then RTO and RPO ≤ 60 minutes is a KPI and the current position is recorded | `test_recovery_plan` |
| AC5 | Given the change, When committed, Then ADR-0003 and this plan are included | `test_adr_0003`, `test_plan_present` |

## Steps (test-first)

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
3. **Refactor.** Remove duplication between DoR, DoD and the review checklist. Each rule lives in one file and the others link to it.
4. Run the test. All checks pass. Record the output below.

## Change Safety gates

- Test script passes locally (no CI yet: #17).
- Every markdown link added resolves to a file in the repo.
- PR reviewed against the review checklist this change introduces.

## Out of scope (YAGNI)

- Filling the market brief, personas, roles, platform record or flow-policy values (#60, #61, refinement).
- ADRs for existing decisions (#58); fixing C4 drift (#59).
- GitHub issue templates and CI enforcement of the DoR.
- Bringing existing stories up to the DoR (done on the issues, not in this change).

## Definition of Done evidence

| AC | Test | Result | Evidence |
|---|---|---|---|
| AC1 | `test_structure`, `test_readme_maps_existing_docs` | ✅ pass | Red on scaffold (missing structure), green after step 2.1 |
| AC2 | `test_dor` | ✅ pass | Red before tailoring; mutation check (removing "RTO") turns it red |
| AC3 | `test_dod`, `test_review_checklist` | ✅ pass | Red before tailoring |
| AC4 | `test_recovery_plan` | ✅ pass | Red before tailoring |
| AC5 | `test_adr_0003`, `test_plan_present` | ✅ pass | ADR-0003 added; plan committed first in `ff2a551` |

Additional gate: `test_links_resolve` passes; a deliberately broken link turns it red.

Run: `bash docs/tests/operating-model.test.sh` → `PASS: all tests` (2026-12-03, local; no CI until #17).

**Limits of these tests.** They prove each document *states* the required rules (by checking for required terms and working links). They don't prove the rules are followed; that is the job of refinement, review and, later, CI checks (#62 and the plan-presence check named in ADR-0003).

## Knowledge updates (System 5)

- ADR-0003: adopt the five-system operating model.
- `docs/` tree, as above.
- Root README links to `docs/`.

## Raising capability

- Pair with whoever runs the next refinement session: walk one story through the new DoR end to end, so the gate is practised, not just read.
- Share afterwards: a short note to the team on how to cite a Runtime Truth baseline once #48 delivers one.

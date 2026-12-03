# Definition of Done (System 2 proof)

Owner: Tech Lead (QA proves it). A story is Done only when **all** of the following hold, or are covered by an exception documented in its [Definition of Ready](../flow-control/definition-of-ready.md#exceptions).

## Proof of the change
- [ ] **A plan of action for the story is committed with the change**, in [plans-of-action/](plans-of-action/), and its *Definition of Done evidence* table is complete.
- [ ] **Every acceptance criterion has a test written first, now passing.** Evidence is linked in the plan.
- [ ] **Only what the requirement needs was changed.** Nothing speculative (YAGNI); single responsibility; the simplest design that passes (KISS).
- [ ] Code analysis clean at the thresholds in [analysis-rules.md](analysis-rules.md).
- [ ] PR reviewed against the [code review checklist](code-review-checklist.md), **including its observability / SRE section**, and approved.

## Proof in Runtime Truth
- [ ] **OpenTelemetry instrumentation in place** (spans, metrics, logs as named in the DoR), following the [telemetry standard](../runtime-truth/telemetry-standard.md).
- [ ] **The SLO met and the SLI used are stated**, and the change has been measured against the recorded baseline in the developer environment. The result is in the plan.
- [ ] **Dashboard JSON committed** (`grafana/dashboards/*.json`) showing the signals that prove the change.

## Proof of recovery
- [ ] Released as a versioned artefact that passed the end-to-end journey tests.
- [ ] **Rolled back to the previous stable version and forward again**, or the rollback path is proven by test.
- [ ] Effect on backup, restore, RTO and RPO checked against the [recovery plan](../deployment-recovery/recovery-plan.md).

## Proof in Knowledge Persistence
- [ ] **ADR** added or updated where a decision was made.
- [ ] **C4 diagram** updated where structure changed.
- [ ] Runbooks, platform record, event map, contracts and other docs updated where affected.
- [ ] The **why** and the context of the change are written down: in the plan, the ADR, or both.

## Acceptance
- [ ] Product Owner accepted against the acceptance criteria.

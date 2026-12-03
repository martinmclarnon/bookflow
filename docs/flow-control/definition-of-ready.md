# Definition of Ready (System 1 gate)

Owner: Product Owner (the Business Analyst runs the gate).

A development team **will not start** a requirement until **every** item below is either complete or covered by a documented exception. On GitHub, a story that meets this gate carries the `dor:ready` label. Until then it carries `dor:incomplete`, and it may not be pulled into development.

## A. Context first: Knowledge Persistence and Runtime Truth

These come before the requirement is written, because they are the context the requirement is derived from.

- [ ] **Knowledge Persistence consulted.** The ADRs, C4 diagrams, event map, contracts, platform record and pedagogical smells that the change touches are listed, with links.
- [ ] **Runtime Truth consulted.** The SLI(s) the change affects are named from [slos.md](../runtime-truth/slos.md). Their **current value is cited from a recorded baseline** in `docs/runtime-truth/baselines/`, with its date and commit.
- [ ] **Context of change confirmed.** A short statement of what will be different once the work is complete: in runtime behaviour, in the measurements (which SLI should move, which way and by how much), in the documentation, and for which personas.

## B. The requirement

- [ ] **Market rationale** stated and linked to [market/market-brief.md](../market/market-brief.md).
- [ ] **Problem and persona** clear (persona / job to be done).
- [ ] **Outcome and how it will be measured**, using the SLIs named in A.
- [ ] **Acceptance criteria in Given / When / Then form, each provable by an automated test.** Ordered security → scalability → performance → functional.

## C. Acceptance criteria every requirement must carry

- [ ] **Observability.** The spans, metrics and logs the change adds or changes, and why each is needed. The SLO it meets and the SLI that measures it. The **dashboard JSON file** that will show it (`grafana/dashboards/*.json`).
- [ ] **Recovery.** How this change is rolled back to the previous stable version. Its effect on backup, restore, RTO and RPO (≤ 60 minutes is the KPI; see the [recovery plan](../deployment-recovery/recovery-plan.md)).
- [ ] **Knowledge.** The ADR to add or update, the C4 diagram to update, and other documents affected. The plan of action is always required, so it isn't listed per story.
- [ ] **User experience proof.** Which end-to-end journey tests cover the change, or which new ones it needs.

## D. Fit

- [ ] **Platform impact** identified (link to [platforms/](../platforms/)).
- [ ] **Designs attached** (if UI), including accessibility criteria.
- [ ] **Dependencies** identified, and the team confirms the story is small enough to finish within cycle-time expectations. If not, split it.
- [ ] **Out of scope** listed (YAGNI).

## Exceptions

No item may be left blank. If an item genuinely doesn't apply, write a **documented exception** in the story: what is excepted, why, who agreed it and when. Examples:

- *Runtime Truth, bootstrapping exception:* the story creates the baseline, so it can't cite one.
- *Observability, docs-only change:* nothing runs, so nothing emits telemetry. Also recorded in the [exception register](../runtime-truth/telemetry-standard.md#exception-register).

"Not thought about yet" is not an exception. It means the story is not ready.

## Writing provable acceptance criteria

| Not provable | Provable |
|---|---|
| "The page should load fast" | Given the reference load profile, When the book list is requested, Then `sli:books-list` p95 latency is under 300 ms |
| "Only admins can delete" | Given a user without the `admin` role, When they call DELETE /orders/{id}, Then the response is 403 and the order still exists |
| "Handle errors gracefully" | Given Kafka is unavailable, When an order is submitted, Then the response is 202 only if the order is stored in the outbox; otherwise 503 |
| "Add some tracing" | Given an accepted order, When its trace is opened in Tempo, Then the HTTP, publish and consume spans share one trace ID, and the `order-recorded` panel in `bookflow-slos.json` counts it |

If a criterion can't be expressed as a test, rewrite it or split the requirement.

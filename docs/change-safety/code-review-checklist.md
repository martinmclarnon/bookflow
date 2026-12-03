# Code review checklist (System 2)

Owner: Tech Lead. Mark comments as **blocking**, **suggestion**, **nit** or **question**. Any unticked item is blocking unless an exception is documented in the story.

## Readiness and proof
1. [ ] The linked story met the [Definition of Ready](../flow-control/definition-of-ready.md) (`dor:ready`) before work started.
2. [ ] The story's **plan of action is committed in this PR**, and it explains **why** the change is made and the context it creates.
3. [ ] Each acceptance criterion has a test that was written first.
4. [ ] Only what the requirement needs is changed.

## Secure → scalable → performant
5. [ ] **Secure:** input validation, authorisation on every path, no secrets, safe dependencies.
6. [ ] **Scalable:** no unbounded growth, stateless where expected, no contention hotspots.
7. [ ] **Performant:** no N+1 queries, unbounded queries or needless allocations.

## Design
8. [ ] **Single Responsibility:** each unit has one reason to change.
9. [ ] **Keep It Simple Silly:** the simplest design that passes.
10. [ ] **You Are Not Going To Need It:** nothing beyond the acceptance criteria.
11. [ ] Errors and edge cases handled.

## Observability / SRE focus

The author answers these in the PR description. The reviewer checks the answers against the code and the dashboard.

12. [ ] **SLA / SLO:** which SLO (from [slos.md](../runtime-truth/slos.md)) this change meets or protects, and any SLA it supports.
13. [ ] **SLI:** which SLI measures it, and the before and after values from the developer environment against the recorded baseline.
14. [ ] **Spans:** what each new or changed span represents and **why** it is needed; context propagates across every boundary touched.
15. [ ] **Metrics:** what each new or changed metric measures and **why**; names and attributes follow the semantic conventions; no unbounded label cardinality.
16. [ ] **Logs:** structured, correlated with trace and span IDs, **why** each log line exists, no PII or secrets.
17. [ ] **Dashboard JSON** committed in this PR showing these signals, and the JSON diff has been reviewed.
18. [ ] If any of 14–17 is missing, a **documented exception** explains why, and it is in the [exception register](../runtime-truth/telemetry-standard.md#exception-register).

## Recovery
19. [ ] Safe to roll back to the previous stable version (database changes follow expand → migrate → contract).
20. [ ] Effect on backup, restore, RTO and RPO is stated.

## Knowledge
21. [ ] ADR added or updated where a decision was made; C4 updated where structure changed.
22. [ ] Runbooks, event map, contracts and other docs updated where affected.
23. [ ] PR is small enough to review well (about 400 lines of code or fewer; documentation lines don't count against this).

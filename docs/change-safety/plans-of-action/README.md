# Change Safety plans of action

**Every user story has a plan of action, and the plan is committed with the change.** A plan is how Change Safety (System 2) is applied to that story, driven by the context in `docs/`. It is also where the **why** of the change is written down: a reviewer, or a future engineer, should understand the reasoning without asking the author.

| Aspect | Command | Branch | Plan file | Where test-first starts |
|---|---|---|---|---|
| Develop: new changes | `/develop <issue>` | `develop/<n>-<slug>` | `develop-<n>-<slug>.md` | A failing test for each new acceptance criterion |
| Refactor: edits | `/refactor <issue>` | `refactor/<n>-<slug>` | `refactor-<n>-<slug>.md` | Characterisation tests that lock in current behaviour |
| Error: fixes | `/error <issue>` | `error/<n>-<slug>` | `error-<n>-<slug>.md` | A failing test that reproduces the defect |

## Order of commits
1. The plan, on its own (`docs: plan of action for #<n>`), once approved.
2. The change, in test-first commits.
3. The plan's *Definition of Done evidence* table, completed.

## Every plan includes
- **Brief:** why the change is made, what changes, what doesn't, and the context it creates.
- **Definition of Ready gate:** one row per [DoR](../../flow-control/definition-of-ready.md) item, ✅ / ⚠️ exception / ❌.
- **Acceptance criteria → tests.**
- **Steps**, test-first (secure → scalable → performant; SRP / KISS / YAGNI).
- **Observability:** spans, metrics, logs, the SLO and SLI, the dashboard JSON, and the before and after values measured against the baseline.
- **Recovery:** rollback path; effect on backup, restore, RTO and RPO.
- **Change Safety gates.**
- **Out of scope (YAGNI).**
- **Definition of Done evidence:** `| AC | Test | Result | Evidence |`
- **Knowledge updates (System 5):** ADRs, C4, runbooks, platform records, glossary, traceability, postmortems.
- **Raising capability:** who to pair with or involve and what they'll learn; what to share afterwards.

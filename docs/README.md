# Knowledge Persistence

This folder is **System 5 (Knowledge Persistence)** of BookFlow's operating model. It holds the product and engineering context that **defines how work flows (System 1, Flow Control)** and **how change is proved safe (System 2, Change Safety)**. It also records what we learn from **Deployment & Recovery (System 3)** and **Runtime Truth (System 4)**.

Everything here is versioned markdown that lives alongside the code and is changed by pull request, like code. The decision to work this way is [ADR-0003](../architectural-decision-records/ADR-0003.md).

**Start here:** [operating-model/principles.md](operating-model/principles.md), then the [Definition of Ready](flow-control/definition-of-ready.md) and [Definition of Done](change-safety/definition-of-done.md).

## Map

| Folder | Feeds system | Accountable owner |
|---|---|---|
| [operating-model/](operating-model/) | All | Product Owner + Architect |
| [flow-control/](flow-control/) | 1 Flow Control | Product Owner |
| [change-requests/](change-requests/) | 1 → 2 | Product Owner (BA writes the acceptance criteria) |
| [change-safety/](change-safety/) | 2 Change Safety | Tech Lead |
| [change-safety/plans-of-action/](change-safety/plans-of-action/) | 2 → 5 | The engineer doing the work; one plan per story, committed with the change |
| [deployment-recovery/](deployment-recovery/) | 3 Deployment & Recovery | DevOps |
| [runtime-truth/](runtime-truth/) | 4 Runtime Truth | DevOps |
| [market/](market/), [product/](product/) | 1 | Product Owner (UX owns research and personas) |
| [requirements/](requirements/) | 1, 2 | Business Analyst |
| [architecture/](architecture/) | 2, 3, 4 | Architect (DevSecOps owns threat models) |
| [platforms/](platforms/) | All | DevOps + Architect |
| [postmortems/](postmortems/) | 4 → 5 → 1, 2 | DevOps |
| [tests/](tests/) | 2 | Tech Lead: tests that prove these documents state the rules |
| [SECURITY.md](SECURITY.md) | 2, 4 | DevSecOps: how to report a vulnerability privately. GitHub shows it in the Security tab. |

## Knowledge that lives outside `docs/`

BookFlow had these before `docs/` existed. They stay where they are, and they are part of Knowledge Persistence.

| Location | What it holds | System |
|---|---|---|
| [../architectural-decision-records/](../architectural-decision-records/) | **All ADRs**, plus the ADR template. The only ADR location. | 5 (engineering) |
| [../c4-diagrams/](../c4-diagrams/) | C4 diagrams (PlantUML). Indexed by [architecture/c4.md](architecture/c4.md). | 5 (engineering) |
| [../EVENT_MAP.md](../EVENT_MAP.md) | Publishers, subscribers and why each event is asynchronous | 4, 5 |
| [../events/](../events/) | Canonical event contracts (JSON Schema) | 2, 5 |
| [../PEDAGOGICAL_SMELLS.md](../PEDAGOGICAL_SMELLS.md) | Smells kept on purpose for teaching, and those fixed | 5 |
| [../grafana/dashboards/](../grafana/dashboards/) | Committed dashboard JSON (Runtime Truth evidence) | 4 |
| [../k6/](../k6/) | Load profiles used to measure Runtime Truth | 4 |

## Rules

1. **If it isn't written here, it isn't known.** Decisions, market changes, platform facts and incidents get recorded. "The code is the documentation" is not accepted.
2. **Document as much as we code.** We aim for as many lines of documentation as lines of code (reported per PR once [#62](https://github.com/martinmclarnon/bookflow/issues/62) lands).
3. **Every role reads [operating-model/roles.md](operating-model/roles.md)** and understands what the other roles own, need and provide.
4. Changes go through a pull request; the folder's owner approves.
5. Files named `_template.md` are templates: copy them, don't fill them in.
6. A file marked **Status: not yet tailored** is the generic template content. It is not BookFlow policy until it is tailored by a pull request.
7. **Knowledge lives only in this repository**: in `docs/` and the locations listed above, never in the GitHub Wiki. The Wiki is disabled (since 2026-12-03) because wiki edits skip pull requests, review and the docs tests, so a page there could drift from the code with nothing to catch it ([#70](https://github.com/martinmclarnon/bookflow/issues/70)).
8. Review cadence: market brief monthly · platform records quarterly · DoR and DoD at any retro where they caused friction · roles yearly or when the team changes.

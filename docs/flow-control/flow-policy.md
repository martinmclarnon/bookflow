# Flow policy (System 1)

**Status: not yet tailored.** This is the generic template from the operating model. It is not BookFlow policy until a pull request tailors it (see [docs/README.md](../README.md), rule 6).

Owner: Product Owner. Review at retros.

## WIP limits
| Stage | WIP limit | Notes |
|---|---|---|
| Ready (meets DoR) | <n> | Replenished at refinement |
| In progress (test-first build) | <n> | Per team; aim for about 1 per pair |
| In review | <n> | Reviews come before starting new work |
| Ready to deploy | <n> | Blue/green release |
| Verifying in production | <n> | Runtime Truth confirms behaviour |

## Pull rules
1. Stop starting, start finishing: help finish or unblock work before pulling new.
2. Pull only items that meet the Definition of Ready.
3. A blocked item is raised the same day; if blocked for more than <n> days, escalate to the PO.

## Classes of service
| Class | Use | Policy |
|---|---|---|
| Expedite | Production incident, security fix | May exceed WIP by 1; still test-first |
| Fixed date | Regulatory or contractual deadline | Scheduled backwards from the date |
| Standard | Most change requests | Ordered by priority |
| Intangible | Tech debt, platform health | <n>% of capacity reserved |

## Flow metrics
Cycle time · throughput · WIP age · flow efficiency · % rejected at the DoR.

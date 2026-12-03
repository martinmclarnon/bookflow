# Service level objectives (System 4)

Owner: DevOps (targets agreed with the Product Owner).

**Status: proposed.** The SLIs below are the candidate catalogue from [#43 Runtime Truth baseline](https://github.com/martinmclarnon/bookflow/issues/43). Queries, targets and windows are set by [#46](https://github.com/martinmclarnon/bookflow/issues/46). Current values come from the first recorded baseline ([#48](https://github.com/martinmclarnon/bookflow/issues/48)). Until then, every story's DoR cites "no baseline yet", which means it **is not ready**.

## Production position
BookFlow isn't deployed. The reference local stack running the reference k6 profile ([#47](https://github.com/martinmclarnon/bookflow/issues/47)) at a known commit is treated as production. Baselines are recorded in `docs/runtime-truth/baselines/<date>-<sha>.md`.

## Catalogue

| ID | Journey | SLI | SLO | Window | Error budget | Current | Query |
|---|---|---|---|---|---|---|---|
| `sli:books-list` | Customer browses books | % of book-list requests that succeed; p95 latency | _#46_ | _#46_ | _#46_ | not measured | _#46_ |
| `sli:blogs-list` | Reader browses blog posts | % of blog-list requests that succeed; p95 latency | _#46_ | _#46_ | _#46_ | not measured | _#46_ |
| `sli:order-accept` | Customer places an order | % of valid order POSTs answered `202`; p95 latency | _#46_ | _#46_ | _#46_ | not measured | _#46_ |
| `sli:order-recorded` | Accepted order reaches audit | % of accepted orders present in audit within 10 s (none lost) | _#46_ | _#46_ | _#46_ | not measured | _#46_ |
| `sli:storefront-load` | Storefront renders the catalogue | % of page loads that show books | _#46_ | _#46_ | _#46_ | not measured | _#46_ |

## Developer experience and recovery measures

These aren't user-facing SLOs, but they are measured the same way and shown on the same dashboard.

| ID | Measures | Target | Current |
|---|---|---|---|
| `dx:edit-to-live` | Seconds from saving a Kotlin file to the change being live | agreed in [#38](https://github.com/martinmclarnon/bookflow/issues/38) | not measured |
| `dx:ci-duration` | p50 CI duration | under 10 minutes ([#3](https://github.com/martinmclarnon/bookflow/issues/3)) | **p50 2 min 1 s** (first values, [#17](https://github.com/martinmclarnon/bookflow/issues/17), 2026-12-03): three PR #69 runs in which every job ran, 1 min 58 s, 2 min 1 s and 3 min 7 s. Cold Gradle cache: pull request builds only read it, and `main` hasn't written one yet. Source: `gh run list --workflow ci.yml --json databaseId,conclusion,startedAt,updatedAt` (started to last update; cancelled runs and runs where jobs were skipped are left out) |
| `rec:backup-age` | Minutes since the last successful off-machine backup (the RPO) | ≤ 60 minutes | no backups |
| `rec:restore-time` | Minutes from total loss to verified service (the RTO) | ≤ 60 minutes | not recoverable |

## Budget policy
When an error budget is exhausted, feature work pauses and reliability work takes priority (a Flow Control class-of-service change). The same applies when `rec:backup-age` or `rec:restore-time` breaches its 60-minute KPI.

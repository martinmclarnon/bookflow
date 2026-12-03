# Recovery plan (System 3)

Owner: DevOps.

## The KPI

**RTO and RPO of 60 minutes or less is a KPI for every product.**

- **RTO (recovery time objective):** from total loss to the latest stable version running, with data restored and the end-to-end journey tests passing, in **60 minutes or less**.
- **RPO (recovery point objective):** **60 minutes or less** of data lost, measured from the last write before the loss.
- **Total loss** means the machine and everything on it are gone. Recovery starts from a clean machine with Docker, Tilt, git and access to GitHub.

## Where recovery artefacts live

Both survive the loss of the machine.

| Artefact | Location | Decided |
|---|---|---|
| Versioned service images | **GHCR**, private: `ghcr.io/martinmclarnon/bookflow-<service>`, tagged with the git SHA; stable versions also tagged `stable-<date>-<sha>` | 2026-12-03 |
| Data backups | A **private GitHub repository** for BookFlow backups, encrypted before they leave the machine; the key is never stored in either repository | 2026-12-03 |
| Code, docs, dashboards, migrations | This repository | — |

## Current position (2026-12-03)

**BookFlow cannot be recovered today. The KPI is not met.**

| Gap | Effect | Fixed by |
|---|---|---|
| Every image is tagged `:latest` | No previous stable version exists to return to | [#51](https://github.com/martinmclarnon/bookflow/issues/51) |
| No journey tests on the full stack | No version can be called "stable" | [#52](https://github.com/martinmclarnon/bookflow/issues/52) |
| No rollback mechanism | A bad change can only be fixed forward | [#53](https://github.com/martinmclarnon/bookflow/issues/53) |
| No backups of Postgres, Mongo or Kafka | Any loss is total; the `nuclear` Tilt resource deletes all data with no way back | [#54](https://github.com/martinmclarnon/bookflow/issues/54) |
| No restore procedure | | [#55](https://github.com/martinmclarnon/bookflow/issues/55) |
| Never drilled | The KPI is unproven | [#56](https://github.com/martinmclarnon/bookflow/issues/56) |

## Per data store

| Store | Holds | RTO | RPO | Backup method | Restore tested | Last DR drill | Result |
|---|---|---|---|---|---|---|---|
| Store DB (Postgres) | Books, publishers, orders schema | ≤ 60 min | ≤ 60 min | none yet | no | never | — |
| Marketing DB (Postgres) | Blog posts | ≤ 60 min | ≤ 60 min | none yet | no | never | — |
| MongoDB `demo-audit` | Audit record of every order | ≤ 60 min | ≤ 60 min | none yet | no | never | — |
| Kafka `create-order` topic | Orders not yet consumed | ≤ 60 min | ≤ 60 min | none yet | no | never | — |

Seed data is rebuilt from the Liquibase changelogs in this repository. Data written at runtime (orders, audit records) is only recoverable from backups.

## Rules
- A backup runs at least every 60 minutes while the stack is up; `rec:backup-age` on the SLO dashboard shows how old the latest one is, and alerts past 60 minutes.
- Restores are tested at every drill. A total-loss drill runs at least quarterly once [#56](https://github.com/martinmclarnon/bookflow/issues/56) is done, and its result is recorded in the table above.
- Rollback procedure: see the [release policy](release-policy.md) and the runbooks in [runbooks/](runbooks/).

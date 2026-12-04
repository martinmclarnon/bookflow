# Telemetry standard (System 4)

Owner: DevOps.

**OpenTelemetry instrumentation is an invariant.** Every change emits the telemetry needed to prove it. The only way not to is a documented exception in the [register](#exception-register) below.

## Where telemetry goes
- **Instrumentation:** the OpenTelemetry Java agent, attached to every Spring Boot service (auto-instrumentation of HTTP, JDBC, Kafka and MongoDB), plus manual spans and metrics where auto-instrumentation doesn't explain the behaviour.
- **Backend:** [`grafana/otel-lgtm`](https://github.com/grafana/docker-otel-lgtm), one container holding the OTLP collector, Tempo (traces), Loki (logs), Prometheus (metrics) and Grafana. Services export over OTLP HTTP to `http://otel-lgtm:4318`.
- **Production position:** BookFlow isn't deployed. The **reference local stack** running the reference k6 profile at a known commit is treated as production, and its measurements are the baseline ([ADR-0003](../../architectural-decision-records/ADR-0003.md)).

## Resource attributes

| Attribute | Required | Today |
|---|---|---|
| `service.name` | Yes | ✅ set per service (`OTEL_SERVICE_NAME`) |
| `service.namespace` | Yes | ✅ `bookflow` |
| `deployment.environment` | Yes | ✅ `local` |
| `service.version` | Yes | ❌ missing; [#49](https://github.com/martinmclarnon/bookflow/issues/49) |
| `deployment.color` | Only where blue/green is used | n/a: see the [release policy exception](../deployment-recovery/release-policy.md#documented-exceptions) |

## Signals
- **Semantic conventions:** follow the OpenTelemetry conventions for HTTP, database and messaging.
- **Traces:** end to end, with context propagated across every boundary, including Kafka record headers.
- **Metrics:** RED for services (rate, errors, duration); USE for resources (utilisation, saturation, errors); business metrics for story outcomes. No unbounded label cardinality.
- **Logs:** structured, correlated with trace and span IDs, **no PII or secrets**.
- **Every signal has a reason.** A span, metric or log line that nobody can explain the purpose of is removed in review.

## From signal to evidence
- Each story names the SLI it affects ([slos.md](slos.md)) and the signals that prove it.
- Those signals appear on a dashboard whose **JSON is committed** in [`grafana/dashboards/`](../../grafana/dashboards/), in the same PR as the change.
- Code review checks the SLA, SLO, SLI and the reason for each signal ([checklist](../change-safety/code-review-checklist.md#observability--sre-focus)).

## Alerts
Symptom-based, linked to a runbook; alert only on user impact or on a recovery KPI at risk (for example `rec:backup-age` over 60 minutes).

## Exception register

Any change that doesn't add the telemetry this standard requires is listed here.

| Date | Change | What is excepted | Why | Agreed by |
|---|---|---|---|---|
| 2026-12-03 | [#57](https://github.com/martinmclarnon/bookflow/issues/57) Operating model docs | All signals | Documentation only; nothing runs or emits | Product Owner: approved with PR #63, merged 2026-12-03 |
| 2026-12-03 | [#64](https://github.com/martinmclarnon/bookflow/issues/64) Plans cite evidence that survives merging | All signals | Documentation and a docs test only; nothing runs or emits | Product Owner, 2026-12-03 |
| 2026-12-03 | [#17](https://github.com/martinmclarnon/bookflow/issues/17) CI on pull requests to main | OpenTelemetry signals and a Grafana dashboard for CI | CI isn't product runtime, and there is no path from GitHub Actions to Grafana. The SLI `dx:ci-duration` and pass/fail results come from GitHub's run history (`gh run list`); `ci-passed` names any failed job. A panel follows only if a data path is built. | Product Owner, 2026-12-03 (DoR gate) |
| 2026-12-03 | [#70](https://github.com/martinmclarnon/bookflow/issues/70) Security policy and triage rules | All signals | Documentation and repository settings only; nothing runs or emits. Alert counts come from the Dependabot API. | Product Owner, 2026-12-03 (DoR gate) |
| 2026-12-03 | [#77](https://github.com/martinmclarnon/bookflow/issues/77) AI reviewer design (ADR-0005) | All signals | Documentation only; nothing runs or emits. The reviewer's own telemetry is #80. | Product Owner, 2026-12-03 (DoR gate) |
| 2026-12-04 | [#78](https://github.com/martinmclarnon/bookflow/issues/78) AI reviewer test set and scorer | OpenTelemetry signals and a dashboard panel | CI only, not product runtime: the score goes to the CI job summary. #80 adds the live score to the dashboard. | Product Owner, 2026-12-03 (DoR gate) |

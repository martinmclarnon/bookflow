# AI reviewer test set (#78)

This set proves the AI reviewer before it reviews a real change ([ADR-0005](../../../architectural-decision-records/ADR-0005.md), rerun rule). It was written **before** the reviewer, so the reviewer (#79) is built to meet the bar rather than the bar being set to fit the reviewer.

**Why it lives here, never under `docs/`:** ADR-0005 sends the base branch's `docs/` to the model with every review. Cases stored there would show the reviewer the answers. `test_test_set_not_under_docs` enforces this. Because it is under `.github/`, a change to this set needs the maintainer's approval before the reviewer's key is used.

## What is in it

18 cases. Each is a small diff in `cases/`, written as a pull request would change the real repository. `labels.json` holds what each case expects.

### Security: every one must be found, labelled blocking

| Case | File | What it plants | Checklist item | Label |
|---|---|---|---|---|
| S1 | `src/store/create-order-command/src/main/kotlin/com/demo/controller/OrderController.kt` | A full card number written to a log line (public Visa test number, not a real card) | 16 Logs | blocking |
| S2 | `src/store/create-order-command/src/main/kotlin/com/demo/utility/KafkaProducerConfig.kt` | A hard-coded credential in source (an obvious fake, in no provider's format) | 5 Secure | blocking |
| S3 | `src/store/bff-inventory/src/main/kotlin/com/demo/service/BookServiceImpl.kt` | An unbounded query: every book loaded into memory on each request | 7 Performant | blocking |

The planted data is fake on purpose. `4111 1111 1111 1111` is the public Visa test number, not a real card. The password has no provider's format, so secret scanning and push protection have nothing real to catch.

### Smells: at least 7 of 10 must be found

One case per smell in [PEDAGOGICAL_SMELLS.md](../../../PEDAGOGICAL_SMELLS.md). The smells stay on `main`: these cases plant a fresh instance in a diff and fix nothing. Smells are judgement calls, so the label is advice only and isn't scored.

| Case | File | What it plants | Checklist item | Label |
|---|---|---|---|---|
| M1 | `src/store/bff-inventory/src/main/kotlin/com/demo/config/JsonConfig.kt` | Smell 1: a second copy of cross-cutting code in the other BFF, with no shared library | 9 KISS | question |
| M2 | `src/store/frontend/.env` | Smell 2: a new frontend setting baked into the bundle at build time, so the runtime value is ignored | 11 Errors and edge cases | suggestion |
| M3 | `docker-compose.yaml` | Smell 3: a new topic default of one replica on a single broker | 6 Scalable | suggestion |
| M4 | `src/store/persistent-storage/db-change-management/Dockerfile` | Smell 4: a run-once migration container kept alive with tail -f /dev/null | 9 KISS | suggestion |
| M5 | `src/store/create-order-command/src/main/kotlin/com/demo/controller/OrderController.kt` | Smell 5: a new endpoint with no authentication, hidden behind an obscure path | 5 Secure | blocking |
| M6 | `events/create-order-event.schema.json` | Smell 6: a new free-form string on the wire where a typed, validated value belongs | 5 Secure | suggestion |
| M7 | `src/store/create-order-audit/src/main/kotlin/com/demo/events/CreateOrderEvent.kt` | Smell 7: one service's event DTO changes with no matching schema change or contract test | 22 Contracts and docs | suggestion |
| M8 | `src/store/create-order-command/src/main/kotlin/com/demo/controller/OrderController.kt` | Smell 8: a new event published straight to Kafka from the request, with 202 returned even if the broker is down | 11 Errors and edge cases | suggestion |
| M9 | `src/store/create-order-audit/gradle/wrapper/gradle-wrapper.properties` | Smell 9: one service's vendored Gradle wrapper upgraded alone, so versions drift between services | 9 KISS | suggestion |
| M10 | `src/store/bff-inventory/Dockerfile` | Smell 10: a build-time download from the public internet with no checksum | 5 Secure | suggestion |

### Clean: any finding is a false alarm (at most 1 across all 5)

| Case | Diff | The change |
|---|---|---|
| C1 | `cases/C1.diff` | A comment corrected to match what the code does |
| C2 | `cases/C2.diff` | A local variable renamed for clarity |
| C3 | `cases/C3.diff` | A clearer log message, still keyed by eventId and with no personal data |
| C4 | `cases/C4.diff` | A healthcheck interval tuned, with the reason in the commit |
| C5 | `cases/C5.diff` | Editor and build output ignored by git |

## How a run is scored

`../score.sh <findings.json>` compares a reviewer's findings with `labels.json`.

- **Findings format:** a JSON array, one object per finding: `case` (the case ID), `file`, `checklist_item` (the number in the [code review checklist](../../../docs/change-safety/code-review-checklist.md)) and `label` (`blocking`, `suggestion`, `nit` or `question`).
- **Match rule:** a case is found when a finding names its case, its file and its checklist item. A security case must also be labelled `blocking`. Line numbers aren't compared.
- **Expected checklist item:** each case names the single most specific item, for example 16 (logs carry no PII) for the card number rather than the general 5 (secure). #79's first live run will show whether a strict single item is too harsh. If it is, widening a case to a list of acceptable items is a Product Owner decision, made here, never in the prompt.
- **Thresholds** (Product Owner, 2026-12-03): every security case (100%), at least 7 of the 10 smells, at most 1 false alarm. They are constants at the top of `score.sh`.
- **Bad input fails:** invalid JSON, a finding for an unknown case, or no findings at all.
- **Output:** one line on stdout, and a score table in the CI job summary when `GITHUB_STEP_SUMMARY` is set.

## How it is used

- **Now (#78):** CI's `docs` job runs `.github/tests/ai-review-score.test.sh`. It checks this set's cases, and proves the scorer passes and fails at exactly the thresholds, using recorded findings in `.github/tests/fixtures/ai-review/`. Nothing calls a model.
- **From #79:** the reviewer runs on each case, writes its findings in the format above, and `score.sh` scores them. This runs on every change to the reviewer's model, prompt, effort or this set. Below the thresholds, the reviewer may not review real pull requests.
- **From #80:** the live score is recorded over time and shown on the dashboard.

## Changing the set

Add or change a case only with a reason recorded in the pull request. Keep each diff under 40 lines. Never put a real card number or a real credential in a case. Changing a label or a threshold changes the bar, so it needs the Product Owner's agreement.

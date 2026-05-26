# Pedagogical smells

This document is the consolidated commentary track for the demo. Some code in this repository is deliberately *less than ideal* — kept that way so audiences can see the smell, discuss the trade-off, and talk about what they would do in production. This file is the single place to look up "what is this and why is it like that?".

It's also the record of what the Tier 3 SOLID refactor **changed**, so audiences can compare the before and after.

The structure of this document mirrors the discussions you'd have on a real engineering team: things we know are not great, that we have consciously deferred.

---

## Smells deliberately kept (and the talking point each represents)

### 1. Two BFFs with zero shared code
**Where:** [src/marketing/bff-blog/](src/marketing/bff-blog/) and [src/store/bff-inventory/](src/store/bff-inventory/)

The blog BFF and the inventory BFF are structurally similar Spring Boot/Kotlin services that share *no* library code. They have separate Gradle builds, separate Dockerfiles, separate dependency graphs.

**Discussion point:** This is how independent micro-services should look — fully self-contained, deployable on their own schedule, no implicit coupling via a shared utility jar. The cost is duplication of cross-cutting concerns (logging setup, JSON config, error handling); the benefit is that they can evolve and ship independently. The "right" answer is context-dependent: teams of <5 people often share too much; teams of >50 often share too little.

### 2. Frontend variables inlined at build time
**Where:** [src/store/frontend/.env](src/store/frontend/.env), [src/store/frontend/src/App.vue](src/store/frontend/src/App.vue)

`VUE_APP_BASE_URL` and `VUE_APP_BOOKS_ENDPOINT` are baked into the JavaScript bundle at `npm run build` time, *not* read from the environment at runtime. The `VUE_APP_BASE_URL` set on the compose service is dead.

**Discussion point:** This is a classic SPA gotcha. Vue/CRA/Vite/Next-with-SSG all do this. To make the bundle configurable at runtime you need a different pattern (e.g. nginx envsubst on a `config.json` the SPA fetches at startup, or `<meta>` tags injected by the serving layer). The demo deliberately ships with the naive setup so the gotcha can be shown live.

### 3. Single-broker Kafka, replication factor 1, single partition
**Where:** [docker-compose.yaml](docker-compose.yaml) (`demo-kafka` service)

The Kafka cluster has one broker, RF=1, and `KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR=1`. This is fine for local dev but would be a major outage waiting to happen in production.

**Discussion point:** Use this to talk about durability, ISR, min.insync.replicas, RF=3 + acks=all as the typical production floor, and partition count as a scaling primitive that you can only grow, never shrink.

### 4. Run-once containers kept alive with `tail -f /dev/null`
**Where:** [src/marketing/persistent-storage/db-change-management/Dockerfile](src/marketing/persistent-storage/db-change-management/Dockerfile) and the store equivalent

Liquibase is a run-to-completion job, but compose has no first-class "init container" concept like Kubernetes. The workaround is `CMD liquibase update && tail -f /dev/null` so the container stays alive after the migration finishes — otherwise compose would mark it "exited" and confuse Tilt.

**Discussion point:** Compare and contrast with Kubernetes `initContainers` (proper lifecycle) and Docker Compose `depends_on: condition: service_completed_successfully` (a cleaner solution available in modern compose versions but not used here).

### 5. Unauthenticated demo APIs
**Where:** all four Spring Boot services

There is no authentication, no authorization, no rate-limiting, no input validation beyond what Spring deserialisation gives you for free. The endpoints have obscure paths (`/v1/q91ts0d5hix47glh552o`) which is "security through obscurity" — not security at all.

**Discussion point:** Demo focus is on async architecture, not auth. In production, every endpoint needs a real auth scheme (OAuth2/OIDC, mTLS, API keys), input validation (Bean Validation, schema enforcement), and rate limits. The obscure paths are an *anti-pattern* worth calling out explicitly.

### 6. `quantity` and `orderDate` are strings on the wire
**Where:** [events/create-order-event.schema.json](events/create-order-event.schema.json) and both DTO implementations

`quantity` should be a positive integer; `orderDate` should be an ISO-8601 timestamp. Both arrive as free-form strings.

**Discussion point:** This is a real production cost — every downstream consumer has to parse and validate the strings independently, and the failure modes are runtime, not compile-time. The fix is stricter schema types (`integer` minimum 1, `string` with `format: date-time`) plus schema-validation tests so the contract is enforced. Left as an exercise so audiences can write the schema themselves and watch it catch bugs.

### 7. No automated contract validation between schema and DTO implementations
**Where:** the absence of any test that loads [events/create-order-event.schema.json](events/create-order-event.schema.json) and asserts the Kotlin DTOs satisfy it

The two `CreateOrderEvent` DTOs (one per service) happen to match the schema because someone wrote them carefully. Nothing prevents drift.

**Discussion point:** In a real shared-contract setup you'd have either:
- A code-generation step (`json-schema-codegen` → Kotlin data classes), so the DTO **is** the schema; OR
- A unit test in each service that serialises a random instance and asserts it conforms (something like `everit-json-schema` for JVM, `ajv` for TypeScript consumers).

Either approach kills drift. Adding it is the natural follow-up exercise.

### 8. No outbox pattern on the producer
**Where:** [CreateOrderProducerServiceImpl.kt](src/store/create-order-command/src/main/kotlin/com/demo/service/CreateOrderProducerServiceImpl.kt)

The producer is now genuinely async (Tier 3 fixed the blocking `.get()`), but it still writes to Kafka *directly* from the HTTP handler. If Kafka is down, the user gets a 202 Accepted but their order is silently lost.

**Discussion point:** The production-grade pattern is the **transactional outbox**: write the event to a local database table in the same transaction as the rest of the work, then a separate process (CDC, polling worker) drains the outbox into Kafka. This gives at-least-once delivery even through broker outages, and combined with idempotency keys (which we now have — see fix #4) gives effectively-once semantics.

### 9. Each service has its own gradle setup with vendored gradle wrapper
**Where:** every service folder

`gradlew`, `gradlew.bat` and `gradle/wrapper/` are duplicated four times. The wrapper version isn't pinned at the repo level.

**Discussion point:** Real monorepos use a parent Gradle build with `includeBuild` or composite builds to share toolchain config. Splitting these into independent gradle projects has the same trade-off as smell #1 (independence vs duplication).

---

### 10. Image pulls from the public internet at every clean build
**Where:** Spring Boot Dockerfiles (`ADD https://repo1.maven.org/...opentelemetry-javaagent-2.10.0.jar`)

Every fresh build of a Spring Boot service downloads the OTel Java agent jar from Maven Central. Fine for a demo machine, but in real CI you'd want this either baked into a base image, pulled through a corporate proxy, or vendored into the repo.

**Discussion point:** Supply-chain risk and build determinism. Even a pinned URL can disappear or get tampered with. Real production builds use a private artifact registry (Artifactory, Nexus, ECR-pull-through) and verify checksums.

---

## Smells fixed in the Tier 3 refactor

The following used to be present and have been resolved. Each row links to the file where the fix lives.

| # | What was wrong | Where it lived | What the fix looks like now |
|---|---|---|---|
| 1 | **SRP** — `DocumentDBServiceImpl` was persisting **and** mapping DTO → Map **and** sanitising keys | [DocumentDBServiceImpl.kt](src/store/create-order-audit/src/main/kotlin/com/demo/service/DocumentDBServiceImpl.kt) | Persistence stays in `DocumentDBServiceImpl`; mapping moved to [OrderEventMapper.kt](src/store/create-order-audit/src/main/kotlin/com/demo/service/OrderEventMapper.kt). Key sanitisation deleted (was solving a problem we didn't have). |
| 2 | **DIP** — `CreateOrderConsumerServiceImpl` depended on the concrete `DocumentDBServiceImpl` | [CreateOrderConsumerServiceImpl.kt](src/store/create-order-audit/src/main/kotlin/com/demo/service/CreateOrderConsumerServiceImpl.kt) | Depends on the `DocumentDBService` interface. Spring picks the bean. |
| 3 | **Layering** — service method `sendCreateOrderEvent` returned `WebResponse` (web-layer DTO) | [CreateOrderProducerService.kt](src/store/create-order-command/src/main/kotlin/com/demo/service/CreateOrderProducerService.kt) | Service is now `publish(event: CreateOrderEvent): Unit`. Controller constructs the `WebResponse`. |
| 4 | **Idempotency** — audit used `UUID.randomUUID()` per message, so replays produced duplicate rows | [Audit.kt](src/store/create-order-audit/src/main/kotlin/com/demo/persistence/entity/Audit.kt) | The Mongo `_id` is the producer-supplied `eventId`. `MongoRepository.save()` upserts by `_id`, so replays overwrite. |
| 5 | **Silent failure** — consumer caught all exceptions, logged, returned `false`, and `ack.acknowledge()` fired anyway → lost messages | [CreateOrderConsumerServiceImpl.kt](src/store/create-order-audit/src/main/kotlin/com/demo/service/CreateOrderConsumerServiceImpl.kt) | Persistence throws; the listener acks only on success. Failure rethrows so Kafka redelivers, and idempotency (#4) makes redelivery safe. |
| 6 | **Sync producer** — `kafkaTemplate.send(...).get()` blocked the HTTP thread on broker ack | [CreateOrderProducerServiceImpl.kt](src/store/create-order-command/src/main/kotlin/com/demo/service/CreateOrderProducerServiceImpl.kt) | Truly async — uses `.whenComplete` for success/error logging. Response is 202 Accepted because the work is now properly off the request path. |
| 7 | **Duplicate DTOs** — `CreateOrderRequest` existed identically in two services, drift undetected | producer & consumer `dto/` packages | Producer keeps `CreateOrderRequest` as the HTTP body shape only. Each service has its own `events/CreateOrderEvent.kt` (the wire shape). The canonical contract is [events/create-order-event.schema.json](events/create-order-event.schema.json). |
| 8 | **Debug endpoint leaking config** — `GET /env` returned the Kafka bootstrap server | [OrderController.kt](src/store/create-order-command/src/main/kotlin/com/demo/controller/OrderController.kt) | Deleted. Controllers shouldn't expose config-introspection endpoints; use Spring Boot Actuator's `/info` (or nothing). |
| 9 | **Misnamed config class** — file `KafkaConsumerConfig.kt` in the producer service was actually a producer config | producer `utility/` | Renamed to [KafkaProducerConfig.kt](src/store/create-order-command/src/main/kotlin/com/demo/utility/KafkaProducerConfig.kt). |
| 10 | **Dead env vars** — `MONGODB_COLLECTION` (never read; entity uses `@Document` annotation) and `auto_create_topics_enable` (a broker config set on a client) | [docker-compose.yaml](docker-compose.yaml) | Both removed. |

---

## How to use this document in a talk

Pick a smell. Walk to the file. Show the code. Explain the trade-off. Move on.

If you find a new smell while building the next demo, add it here rather than fixing it silently — the *visibility of the trade-off* is what makes this codebase useful for teaching.

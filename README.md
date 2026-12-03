# BookFlow

An event-driven bookstore demo platform. Built with Kotlin, Spring Boot, JPA, Kafka, MongoDB, and Vue, orchestrated locally by Tilt over Docker Compose. The OpenTelemetry-powered observability stack lets you watch traces flow end-to-end across the Kafka boundary — that's the demo.

> BookFlow grew out of [mcs-talk-demo-platform](https://github.com/martinmclarnon/mcs-talk-demo-platform) — the original conference-talk codebase — distilled into a tighter, demo-ready teaching aid that covers every pattern shown live: event-driven architecture, OpenTelemetry tracing, BFFs, BDD, and Tilt-based local dev.

## Table of Contents
- [Getting Started](#getting-started)
- [Requirements](#requirements)
- [API Overview](#api-overview)
- [Tiltfile Setup](#to-use-the-tiltfile)
- [Testing](#testing)
- [License](#license)

## Getting Started

At the current state of development the "team" have developed
- a web frontend,
- two PostgreSQL databases,
- one Mongo database,
- two query backend-for-frontend (bff) services,
  - one with a response of a book inventory list,
  - one with a response of blog entries that could be used by a feed,
- a "Create-Order-Command" service that will produce a message onto a topic, "Create-Order" in a Kafka message queue,
- a "Command-Event-Action-Audit" service that will listen to the "Create-Order" topic and write these messages to a Mongo database.

### Requirements

- Java 17 or later
- Kotlin 1.9.25 or later
- Spring Boot 3.3.4
- Maven Central for dependency management

### Installing Dependencies

The required dependencies are listed in the `build.gradle.kts` files and include some of the following key libraries:

- Spring Boot Starter Data JPA
- Spring Boot Starter Web
- Jackson Module Kotlin
- Cucumber for BDD testing
- JUnit for unit testing
- Mockito for mocking in tests

You can build individual projects and install dependencies with:

```bash
./gradlew build
```

### API Overview

```bash
GET /v1/vqjc110wa0tel38k75lw
```

This API endpoint returns a paginated list of blogs.

Parameters:
size (optional): Number of blog entries to return (default is 10).
page (optional): Page number to return (default is 0).

Response:
HTTP Status: 200 OK
Response Body: JSON object containing the list of blog posts.

```json
{
  "code": 200,
  "status": "OK",
  "data": [
    {
      "id": "12345",
      "post": "Sample blog post content"
    }
  ]
}
```

```bash
GET /v1/q91ts0d5hix47glh552o
```

This API endpoint returns a paginated list of books.

Parameters:
size (optional): Number of books to return (default is 10).
page (optional): Page number to return (default is 0).

Response:
HTTP Status: 200 OK
Response Body: JSON object containing the list of books.

```json
{
  "code": 200,
  "status": "OK",
  "data": [    
    {
        "id": "{{$randomUUID}}",
        "title": "Sample book title",
        "isbn": "Sample book isbn",
        "author": "Sample book author",
        "publisher": "Sample book publisher",
        "publishedDate": "Sample book published date",
        "numberOfPages": 100,
        "languageWrittenIn": "The language the Sample book is written in",
        "review": "Sample book review"
    }
  ]
}
```

```bash
POST /v1/x1wwg6t2hdc5ukvejdf5
```

This API endpoint accepts a request payload.

Request:

```json
{
  "bookId": "{{$randomUUID}}",
  "userId": "{{$randomUUID}}",
  "quantity" : "{{$randomInt}}",
  "orderDate" : "{{$randomDatePast}}"
}
```

This payload will be added to a Kafka queue and the create-order-audit application will write to a collection in a MongoDB

### Local Development Environment

The local stack is orchestrated by **Tilt** on top of **Docker Compose** — no Kubernetes cluster required.

#### Prerequisites
- Docker Desktop (running)
- [Tilt](https://docs.tilt.dev/install.html) v0.30 or later

#### Bring everything up
```bash
$ tilt up
```
Open the Tilt dashboard at <http://localhost:10350>. Infrastructure services (Kafka, Postgres, Mongo, AKHQ, pgAdmin, schema migrations) auto-start. Application services (BFFs, order command/audit, frontend) are **manual-trigger** — click ▶ on each in the dashboard when ready.

#### Tear down
| Command | Effect |
|---|---|
| `tilt down` | Stops containers. Volumes (databases) preserved. |
| `nuclear` resource in Tilt UI | `docker compose down --volumes` — full wipe, databases included. |

#### Service endpoints
| Service | URL |
|---|---|
| Grafana — observability (admin/admin) | <http://localhost:3000> |
| Create-order event flow dashboard | <http://localhost:3000/d/bookflow-event-flow> |
| Store frontend | <http://localhost:8083> |
| Inventory BFF — list books | <http://localhost:8082/n86e5252c4bve2egkraw/v1/q91ts0d5hix47glh552o> |
| Blog BFF — list blogs | <http://localhost:8081/q824phylj42i77kdpvrq/v1/vqjc110wa0tel38k75lw> |
| Create-order command — POST orders | <http://localhost:8084/wy6lr1lqj4fc6nqel99s/v1/x1wwg6t2hdc5ukvejdf5> |
| AKHQ (Kafka UI) | <http://localhost:8080> |
| pgAdmin | <http://localhost:8090> |

#### Observability stack
The four Spring Boot services run with the OpenTelemetry Java agent attached (auto-instrumented — no code changes). Traces, metrics, and logs are exported via OTLP to the [`grafana/otel-lgtm`](https://github.com/grafana/docker-otel-lgtm) container, which bundles Grafana, Loki (logs), Tempo (traces), and Prometheus (metrics) in a single image.

| Action | Where |
|---|---|
| Watch the system in motion | Trigger the `k6` resource in the Tilt UI (submits orders at 2 req/s) |
| See the end-to-end trace | Grafana → Explore → Tempo → Search → pick a recent trace |
| See service topology | Grafana → Explore → Tempo → Service Graph |
| Logs correlated to a trace | Click a span in Tempo → "Logs for this span" |
| Curated event-flow dashboard | <http://localhost:3000/d/bookflow-event-flow> |

#### Architecture and discussion documents
| Document | Purpose |
|---|---|
| [docs/](docs/README.md) | **Start here.** The team's operating model: Definition of Ready and Done, review checklist, plans of action, SLOs, release and recovery policy ([ADR-0003](architectural-decision-records/ADR-0003.md)). |
| [EVENT_MAP.md](EVENT_MAP.md) | Publisher/subscriber map showing how user actions translate into Kafka events and downstream side-effects. |
| [events/](events/) | Canonical event-contract directory — JSON schemas that all producers and consumers must conform to. |
| [PEDAGOGICAL_SMELLS.md](PEDAGOGICAL_SMELLS.md) | Commentary track for the demo — which smells in this codebase are deliberate (and which were fixed in the SOLID refactor), plus the talking point each represents. |

### Testing

The projects are configured for behaviour-driven development (BDD) using Cucumber and unit testing with JUnit. Mocking is handled by Mockito.

#### Running Unit Tests
To run the unit tests, use the following command:

```bash
$ ./gradlew test
```

#### Running BDD Tests
To execute the Cucumber tests, use:

```bash
$ ./gradlew execute-bdd-tests
```
This will run all feature files located in src/test/resources/features.

Tilt will manage the tests being run via the Dockerfiles.

#### Continuous integration

Every pull request to `main`, and every push to `main`, runs [`.github/workflows/ci.yml`](.github/workflows/ci.yml) on GitHub Actions. Pull requests stay drafts until it passes. The single check to look at is **`ci-passed`**: it fails if any job failed, and names that job.

The jobs, and the same commands to run locally:

| Job | Runs when | Local command |
|---|---|---|
| `services (<dir>)` | that service changed | `cd <dir> && ./gradlew test execute-bdd-tests` (JDK 17) |
| `frontend` | `src/store/frontend` changed | `cd src/store/frontend && npm ci && npm run build` (Node 24) |
| `docs` | always | `bash docs/tests/operating-model.test.sh && bash .github/tests/ci-workflow.test.sh` |

A push to `main`, or a change under `.github/`, runs every job. Why it's built this way: [ADR-0004](architectural-decision-records/ADR-0004.md).

### License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
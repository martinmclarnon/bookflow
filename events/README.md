# Event contracts

This directory is the **single source of truth** for the asynchronous events that flow over Kafka in this platform. The JSON Schemas here define the wire shape; every producer and consumer must conform.

## Why a schema directory rather than a shared Kotlin module?

In a real-world polyglot or distributed system, producers and consumers rarely share *code* — they share a *contract*. A schema (JSON Schema, Avro, Protobuf, OpenAPI) is the canonical artefact; each service implements its own wire DTO in its own language and validates it against the schema in CI.

Sharing Kotlin code across two independently-deployable services would couple their build pipelines and their language runtime versions, which defeats the point of having two services.

So:
- Schemas live here.
- Each service has its own DTO that implements the schema (currently both Kotlin, but they could just as well be Java, TypeScript, Go).
- The PEDAGOGICAL_SMELLS.md document at the repo root lists "no automated contract validation" as a deliberate next-step exercise rather than a Tier 3 in-scope item.

## Current events

| Event | Schema | Producer | Subscribers |
|---|---|---|---|
| `create-order` | [create-order-event.schema.json](create-order-event.schema.json) | [demo-create-order-command](../src/store/create-order-command/) | [demo-create-order-audit](../src/store/create-order-audit/) |

## Adding a new event

1. Drop a new `*.schema.json` file in this directory.
2. Reference it from the publishing service's DTO with a `// @schema` comment so reviewers can find the contract.
3. Add a row to the table above.
4. Add a section to [EVENT_MAP.md](../EVENT_MAP.md) explaining the user workflow and *why* an event was chosen over a synchronous call.

## Contract enforcement (not yet in place)

The schemas are not currently validated against the DTO implementations at build time. A realistic next step would be:

- **Producer side**: a unit test that serialises an instance of the DTO with random data and asserts it validates against the schema.
- **Consumer side**: a unit test that takes a known-good JSON payload (committed alongside the schema as `examples/`) and asserts the DTO deserialises it cleanly.

The discipline this enforces — *the schema is law, the DTO is an implementation detail* — is what makes a shared-contract model work in practice. Without it, the two sides drift silently. This is left as an exercise so audiences can see the gap.

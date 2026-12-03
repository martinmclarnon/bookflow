# Release policy (System 3)

Owner: DevOps.

## Where BookFlow "runs in production"
BookFlow isn't deployed to a hosted environment. The **reference local stack** (Tilt over Docker Compose, running the reference k6 profile at a known commit) is treated as production ([ADR-0003](../../architectural-decision-records/ADR-0003.md)).

## Every release
1. **Build once:** an immutable, versioned image per service, published to GHCR and tagged with the git SHA ([#51](https://github.com/martinmclarnon/bookflow/issues/51)).
2. **Prove the user experience:** the end-to-end journey tests run against the full stack at that version. Only a version that passes them is tagged `stable-<date>-<sha>` ([#52](https://github.com/martinmclarnon/bookflow/issues/52)).
3. **Switch** the reference stack to the new version and **watch Runtime Truth** (SLOs, errors, latency) against the recorded baseline.
4. **If health degrades, roll back** to the previous stable version ([#53](https://github.com/martinmclarnon/bookflow/issues/53)).
5. **Database changes follow expand → migrate → contract**, so the previous stable version keeps working against the new schema.

## Documented exceptions

| Service / change | Strategy used instead | Reason | Approved by | Review date |
|---|---|---|---|---|
| All services on the reference local stack | Versioned switch with rollback to the previous stable tag, instead of blue/green | One machine and one Compose project; running two colours side by side would double the stack for no teaching or safety gain. Rollback to a stable tag gives the same recovery guarantee. | Proposed in #57; approved when its PR is approved | When BookFlow is first deployed to a hosted environment |

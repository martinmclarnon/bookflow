# Principles (non-negotiable)

1. **Product is market aware and shares it.** Market, competitor, customer and regulatory context is shared with the whole team; every change request states its market rationale.
2. **Platforms are transparent.** Development and Operations are open about the technical *and* non-technical aspects of the platforms products run on (see [platforms/](../platforms/)).
3. **Test Driven Development is the North Star** for Engineering, Development and Operations: red → green → refactor.
4. **Acceptance criteria are part of the Definition of Ready, so the Definition of Done can be proved.** Done means every acceptance criterion has a passing test.
5. **Value from code: secure first, then scalable, then performant.** When these conflict, the earlier one wins.
6. **Single Responsibility Principle · Keep It Simple Silly · You Are Not Going To Need It.**

## The five interlocking systems

1. **Flow Control**: Definition of Ready, WIP limits, classes of service. *Accountable: Product Owner*
2. **Change Safety**: TDD, code analysis, PRs, code reviews. *Accountable: Tech Lead*
3. **Deployment & Recovery**: IaC, CI/CD, versioned releases, recovery. *Accountable: DevOps*
4. **Runtime Truth**: OpenTelemetry instrumentation and a centralised observability backend. *Accountable: DevOps*
5. **Knowledge Persistence**: this folder and the locations it maps; it defines Systems 1 and 2. *Accountable: Product Owner (product context) and Architect (engineering context)*

## BookFlow invariants

These are how the five systems work on this team. They are stricter than the general principles above, and where they differ, these win.

### 1. Flow Control: no development without a complete Definition of Ready
- A development team **will not start** a requirement until its [Definition of Ready](../flow-control/definition-of-ready.md) is complete.
- Readiness starts from **Knowledge Persistence and Runtime Truth, consulted first**: the relevant ADRs, C4 diagrams and records, and the measured current position of the product.
- The requirement confirms the **context of change**: what will be different, for whom, and what the measurements should show once the work is complete.

### 2. Change Safety: change only what the requirement needs, and prove it
- Change only what is needed to meet the requirement or the minimum viable product. Nothing speculative.
- Every change is documented by a **plan of action for its user story, committed with the change** ([plans-of-action/](../change-safety/plans-of-action/)).
- Every change has **tests** and **OpenTelemetry instrumentation**.
- The developer environment lets the developer **measure the change against the known current production position** (the Runtime Truth baseline).

### 3. Deployment & Recovery: proven versions, recoverable from anything
- Every change goes through a process that measures the integrity and quality of the product against tests that prove **as much of the user experience as possible**.
- The product can be **recovered to any previous stable version** at any point, including **complete recovery from total loss**.
- **RTO and RPO of 60 minutes or less is a KPI for every product.** See the [recovery plan](../deployment-recovery/recovery-plan.md).

### 4. Runtime Truth: the context every requirement is derived from
- Runtime Truth, with Knowledge Persistence, is **consulted first**, so that any change made through Change Safety is understood before it is made.
- **OpenTelemetry instrumentation is an invariant.** Any exception is documented, with the reason, in the [telemetry standard's exception register](../runtime-truth/telemetry-standard.md#exception-register).
- Code reviews include an **observability / SRE focus**: what SLA and SLO the change meets, which SLI measures it, and why each log, metric and span exists. The signals are shown on a dashboard whose **JSON is committed**.

### 5. Knowledge Persistence: the why, not just the what
- **Why** a change was made, and its context, are documented. "The code holds the truth, so well-written code is documentation enough" is not accepted on this team.
- We aim for **as many lines of documentation as lines of code**.
- **ADRs are mandatory. C4 diagrams are mandatory. Plans of action for every user story are mandatory.**

## Proof chain
Runtime Truth baseline + Knowledge Persistence → market need → change request → acceptance criteria (DoR) → failing test → simplest secure code → passing test → refactor → OpenTelemetry signals + dashboard JSON → analysis + PR review (including SRE focus) → CI/CD → versioned, journey-tested release → Runtime Truth confirms the change against the baseline → learning recorded here.

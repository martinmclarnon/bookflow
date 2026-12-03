# Roles: how we understand each other

**Status: not yet tailored.** This is the generic template from the operating model. It is not BookFlow policy until a pull request tailors it (see [docs/README.md](../README.md), rule 6).

Every role reads this whole page, not just their own section. Knowing what the others own, need and provide is part of Knowledge Persistence.

| Role | Accountable (A) / Responsible (R) |
|---|---|
| Product Owner | A: 1 Flow Control · R: product knowledge |
| Business Analyst | R: Definition of Ready and acceptance criteria · R: requirements knowledge |
| UX | R: designs and UX criteria in the DoR · R: research knowledge |
| Architect | A: engineering knowledge · contributes to Systems 2, 3, 4 |
| Tech Lead | A: 2 Change Safety |
| QA | R: proving the Definition of Done |
| DevOps | A: 3 Deployment & Recovery · A: 4 Runtime Truth · R: platform records |
| DevSecOps | R: code analysis (2) · R: supply chain (3) · R: threat models |

---

## Product Owner
- **Purpose:** maximise value; own the *why* and *what*; stay market aware and share it.
- **Owns:** `market/`, `product/`, `flow-control/`, priority of `change-requests/`.
- **Needs from others:** feasibility and cost (Architect, Tech Lead), platform facts (DevOps), security and compliance constraints (DevSecOps), user evidence (UX), testable acceptance criteria (BA, QA).
- **Gives to others:** market rationale, outcomes and metrics, priorities, accept/reject decisions.
- **Ask them about:** why are we doing this? What matters most? What can we drop?

## Business Analyst
- **Purpose:** turn needs into precise, testable, traceable requirements.
- **Owns:** `requirements/`, the acceptance criteria in every change request, and gatekeeping the DoR.
- **Needs from others:** priorities and market context (PO), journeys (UX), NFR feasibility (Architect), security requirements (DevSecOps), testability review (QA).
- **Gives to others:** Given / When / Then acceptance criteria, business rules, glossary, traceability.
- **Ask them about:** what exactly should happen, including the edge cases and exceptions?

## UX
- **Purpose:** make sure we build the right thing, usable and accessible, for real people.
- **Owns:** `product/personas/`, research, design-system decisions, UX and accessibility acceptance criteria.
- **Needs from others:** market and outcome (PO), requirements (BA), feasibility (Tech Lead), behavioural telemetry (DevOps / Runtime Truth).
- **Gives to others:** evidence about users, flows, prototypes, handoff specs covering every state.
- **Ask them about:** will users understand and succeed at this? Is it accessible?

## Architect
- **Purpose:** shape systems that are secure, then scalable, then performant, and simple enough to evolve.
- **Owns:** `architecture/` (ADRs, C4, fitness functions), co-owns `platforms/`, accountable for engineering knowledge.
- **Needs from others:** outcomes and market expectations of scale (PO), NFRs (BA), delivery realities (Tech Lead), operational facts (DevOps), threats (DevSecOps).
- **Gives to others:** ADRs, target architecture, fitness functions, design guardrails for Change Safety.
- **Ask them about:** is this the right structure? What are we trading off?

## Tech Lead
- **Purpose:** deliver maintainable, test-driven software through the team.
- **Owns:** `change-safety/` (TDD standard, review checklist, analysis rules, plans of action).
- **Needs from others:** ready work with testable acceptance criteria (PO, BA), architecture guardrails (Architect), pipelines (DevOps), security rules (DevSecOps), test strategy (QA).
- **Gives to others:** technical designs, estimates, reviewed and proven changes, tech-debt visibility.
- **Ask them about:** how do we build this, how long will it take, and what is the risk?

## QA
- **Purpose:** lead the quality strategy; prove the Definition of Done.
- **Owns:** `change-safety/` test strategy content and `requirements/traceability.md` (AC → test → result).
- **Needs from others:** testable acceptance criteria (BA), testable designs (Architect, Tech Lead), environments and pipeline gates (DevOps).
- **Gives to others:** risk-based test approach, evidence of Done, release readiness.
- **Ask them about:** how do we know it works? What could break?

## DevOps
- **Purpose:** ship small changes safely and often; keep production reliable and observable.
- **Owns:** `deployment-recovery/`, `runtime-truth/`, `postmortems/`, co-owns `platforms/`.
- **Needs from others:** architecture topology (Architect), release plans (Tech Lead, PO), security controls (DevSecOps).
- **Gives to others:** pipelines, blue/green releases, recovery, OpenTelemetry standards, SLOs, platform transparency.
- **Ask them about:** how does this get to production and back? What is production telling us?

## DevSecOps
- **Purpose:** make security built-in, automated and continuous.
- **Owns:** `architecture/threat-models/`, security rules in `change-safety/analysis-rules.md`, security sections of `platforms/`.
- **Needs from others:** data classification and compliance scope (PO, BA), architecture (Architect), pipeline access (DevOps).
- **Gives to others:** security acceptance criteria, threat models, scanning gates, supply-chain controls, risk decisions.
- **Ask them about:** how could this be abused? What is the residual risk?

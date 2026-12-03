# TDD standard (System 2): the North Star

**Status: not yet tailored.** This is the generic template from the operating model. It is not BookFlow policy until a pull request tailors it (see [docs/README.md](../README.md), rule 6).

Owner: Tech Lead.

## Cycle
1. **Red:** pick one acceptance criterion and write a failing test that expresses it.
2. **Green:** write the simplest secure code that passes it.
3. **Refactor:** Single Responsibility, Keep It Simple Silly, You Are Not Going To Need It; tests stay green.
4. Repeat until every acceptance criterion passes.

## Order
Security tests first (authorisation denials, input validation, abuse cases), then scalability, then performance, then functional detail. Optimise only when a test or SLO demands it.

## Traceability
- Test names or tags reference the CR and AC: `CR-0042 AC1: rejects delete without admin role`.
- The CR's acceptance-criteria table links to each test.

## Levels
| Level | Use for | Tooling |
|---|---|---|
| Unit | Business logic | <framework> |
| Integration | Real dependencies via containers | <tool> |
| Contract | Service boundaries | <tool> |
| Acceptance / E2E | Critical journeys only | <tool> |
| Infrastructure | IaC policy and plan tests | <tool> |

## Rules
- No production code without a failing test.
- Flaky tests are fixed or quarantined within <n> days.
- Tests are code: the review checklist applies to them too.

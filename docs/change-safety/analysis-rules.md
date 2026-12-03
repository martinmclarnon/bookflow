# Code analysis rules (System 2)

**Status: not yet tailored.** This is the generic template from the operating model. It is not BookFlow policy until a pull request tailors it (see [docs/README.md](../README.md), rule 6).

Owners: Tech Lead (quality rules) and DevSecOps (security rules).

| Check | Tool | Runs at | Blocks merge when |
|---|---|---|---|
| Format / lint | <tool> | pre-commit, PR | any error |
| Complexity | <tool> | PR | cyclomatic complexity > <n> per function |
| Secrets | <tool> | pre-commit, PR | any finding |
| SAST | <tool> | PR | High or Critical, high confidence |
| Dependencies (SCA) | <tool> | PR, nightly | exploitable High or Critical |
| IaC scan | <tool> | PR | High or Critical misconfiguration |
| Container scan | <tool> | build | Critical with a fix available |
| Test coverage of changed code | <tool> | PR | below <n>% (a guide, not a goal) |

Findings that don't block become tracked tickets. Exceptions are recorded with an owner and an expiry date.

# Code analysis rules (System 2)

**Status: Partly tailored.** The [Security findings](#security-findings) section is BookFlow policy ([#70](https://github.com/martinmclarnon/bookflow/issues/70)). The tool table below is still the generic template; [#67](https://github.com/martinmclarnon/bookflow/issues/67) tailors the tool table when code analysis runs in CI. Until then it isn't BookFlow policy (see [docs/README.md](../README.md), rule 6).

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

## Security findings

BookFlow policy since [#70](https://github.com/martinmclarnon/bookflow/issues/70). Response times agreed by the Product Owner, 2026-12-03.

**Where they live:** the repository's **Security tab**. That covers Dependabot alerts now, and code scanning once [#67](https://github.com/martinmclarnon/bookflow/issues/67) runs it. Reports from outside researchers arrive there too, as private advisories; [SECURITY.md](../SECURITY.md) tells researchers how to report.

**Who triages:** the maintainer, in the DevSecOps role.

**How fast:** each alert in the Security tab is fixed, or dismissed with a reason, within its deadline. The clock starts on the day the alert opens.

| Severity | Fixed or dismissed within |
|---|---|
| Critical | 14 days |
| High | 30 days |
| Medium (GitHub: moderate) | 90 days |
| Low | at the next dependency refresh ([#20](https://github.com/martinmclarnon/bookflow/issues/20)) |

**Outside reports:** they follow [SECURITY.md](../SECURITY.md): acknowledged within 5 working days, assessed within 15. Once accepted, an outside report gets the same deadlines as the table above, by its severity, counted from the day the report is accepted. The reporter is told the planned fix date (Product Owner decision, 2026-12-03).

**Dismissing a finding:** choose GitHub's reason for that alert type, and add a comment that says why and links the story or decision. Dependabot's reasons are "fix started", "inaccurate", "no bandwidth", "not used" and "tolerable risk". Code scanning's are "false positive", "won't fix" and "used in tests". GitHub makes the comment optional; this project doesn't ([#67](https://github.com/martinmclarnon/bookflow/issues/67) SEC3). A dismissal without a comment is reopened.

**Fixing a finding:** through a normal pull request, with a test where the fix changes behaviour.

**From when:** these deadlines apply to alerts opened after #70 merges (from the date of its merge commit on `main`). The 136 Dependabot alerts that were open before that (baseline 2026-12-03) are triaged by [#74](https://github.com/martinmclarnon/bookflow/issues/74), which has its own deadline.

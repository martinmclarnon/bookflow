# Security policy

BookFlow is a demonstration platform for talks and workshops. It isn't deployed as a service, but its code is public and people copy it, so we treat security reports seriously.

## Supported versions

Only the `main` branch is supported. Fixes are made on `main`; there are no release branches to patch.

## Reporting a vulnerability

Report it privately, through GitHub:

**https://github.com/martinmclarnon/bookflow/security/advisories/new**

Only the project's maintainers and security managers can see a private report.

Please **never use a public issue**, discussion or pull request to report a vulnerability. That tells everyone about the flaw before it can be fixed.

A useful report includes:
- the file, endpoint or event affected
- the steps to reproduce it
- what an attacker could do with it

## What happens next

| Step | When |
|---|---|
| We acknowledge your report | within **5 working days** |
| We assess it, and tell you whether we accept it and why | within **15 working days** |

If we accept it:
1. We tell you the planned fix date. It follows our deadline by severity: critical within 14 days, high 30, medium 90, counted from the day we accept your report. For a low-severity report, we agree the date with you.
2. We fix it through a normal pull request, with a test that proves the fix.
3. Once the fix is on `main`, we publish the security advisory.
4. We credit you in the advisory, if you'd like us to.

If we decline it, we explain why.

There is no bug bounty.

## For the team

How the project handles security findings from its own tools (Dependabot, and code scanning once it runs), including fix deadlines by severity, is in [change-safety/analysis-rules.md](change-safety/analysis-rules.md#security-findings).

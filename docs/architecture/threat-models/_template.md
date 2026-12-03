# Threat model: <system / feature>

Owner: DevSecOps (with the Architect) · Date: · Data classification:

## Data flow and trust boundaries
```mermaid
flowchart LR
  user([User]) --> app[App] --> db[(Data)]
```
## Threats (STRIDE)
| # | Element | Category | Threat | Likelihood | Impact | Mitigation | Security AC / test |
|---|---|---|---|---|---|---|---|

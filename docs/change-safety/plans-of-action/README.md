# Change Safety plans of action

**Every user story has a plan of action, and the plan is committed with the change.** A plan is how Change Safety (System 2) is applied to that story, driven by the context in `docs/`. It is also where the **why** of the change is written down: a reviewer, or a future engineer, should understand the reasoning without asking the author.

| Aspect | Command | Branch | Plan file | Where test-first starts |
|---|---|---|---|---|
| Develop: new changes | `/develop <issue>` | `develop/<n>-<slug>` | `develop-<n>-<slug>.md` | A failing test for each new acceptance criterion |
| Refactor: edits | `/refactor <issue>` | `refactor/<n>-<slug>` | `refactor-<n>-<slug>.md` | Characterisation tests that lock in current behaviour |
| Error: fixes | `/error <issue>` | `error/<n>-<slug>` | `error-<n>-<slug>.md` | A failing test that reproduces the defect |

## Order of commits
1. The plan, on its own (`docs: plan of action for #<n>`), once approved.
2. The change, in test-first commits.
3. The plan's *Definition of Done evidence* table, completed. Cite evidence by pull request number (see below).

## Citing evidence

A plan is read long after its branch is gone, so its evidence must still resolve then.

- **Cite the pull request number** for anything on the story's own branch: "plan committed first (PR #63)". A pull request number survives every merge method.
- **Cite a commit hash only if it is reachable from `main`.** Rebase and squash merges give a branch's commits new hashes, so a hash copied from the branch stops resolving once the branch is deleted. After merge, the `main` hash can be added beside the PR: "PR #63; on `main` as `01fa229`".
- **Never rely on a hash because it exists in your clone.** A local clone keeps a deleted branch's commits for a while, so "it works for me" proves nothing.
- **Naming a hash on purpose** (for example, to describe a defect) is allowed only if it is listed, with the file and a reason, in [`docs/tests/known-non-citations.txt`](../../tests/known-non-citations.txt).

`test_cited_commits_on_main` in [`docs/tests/operating-model.test.sh`](../../tests/operating-model.test.sh) enforces this for every plan, ADR and other document in `docs/`. It needs the repository's full history: in CI, check out with `fetch-depth: 0` (#17).

## Every plan includes
- **Task brief:** why the change is made, what changes, what doesn't, and the context it creates.
- **Definition of Ready gate:** one row per [DoR](../../flow-control/definition-of-ready.md) item, ✅ / ⚠️ exception / ❌.
- **Acceptance criteria → tests.**
- **Plan of action**, test-first: red → green → refactor, step by step.
- **Engineering decisions.** One subsection per discipline, each with the **decision**, **why**, and a **concrete example** (a file path, test name, payload, query, command or config value; not a general statement). "Not applicable" only with the reason.
  - **TDD:** which tests come first, at which level, in what order.
  - **SRP:** the units changed or created, and the one reason each has to change.
  - **KISS:** the simplest design that passes, and the more complex alternative rejected.
  - **YAGNI:** what was deliberately not built.
  - **O11y:** spans, metrics and logs and why each exists; the SLO met and the SLI measuring it; the dashboard JSON; before and after values against the baseline.
  - **Secure:** threats considered; the controls and security tests.
  - **Scalable:** behaviour as load, data or consumers grow; limits introduced.
  - **Performant:** targets and how they are measured against the baseline.
  - **NFRs:** the other non-functional requirements that apply, including recoverability (rollback; effect on backup, restore, RTO and RPO), availability, accessibility and compatibility.
- **Scope:** **In scope**, with a concrete example of what will exist when done; **Not in scope**, with why and where it's tracked.
- **Environment data:** if the change needs data, what each environment (local developer stack, CI, reference stack) needs, its source, and a concrete example. Otherwise "No data requirement" and why.
- **Change Safety gates.**
- **Definition of Done evidence:** `| AC | Test | Result | Evidence |`
- **Knowledge updates (System 5):** ADRs, C4, runbooks, platform records, glossary, traceability, postmortems.
- **Raising capability:** who to pair with or involve and what they'll learn; what to share afterwards.

## Story status on the board
- **In Progress:** set by `/develop` once the story passes the DoR and its branch exists. The story is assigned to the GitHub user who started it.
- **Done:** set only when **every CI check on the story's pull request has passed**. BookFlow isn't deployed, so passing CI tests are the proof. A local test run, PR approval or merge doesn't move a story to Done. If the pull request has no CI checks, the story stays In Progress.
- Board **Done** means the change is proven by CI. The remaining [Definition of Done](../definition-of-done.md) items (review against the checklist, knowledge updates, Product Owner acceptance) are checked when the pull request is approved.

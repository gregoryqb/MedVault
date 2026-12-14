---
inclusion: always
---

# MedVault — Completion Policy

The completion contract for **every** change to MedVault, whether it came from a spec or a plain
chat request. Deliberately short — it loads on every turn.

Reference material lives elsewhere and loads on demand:

- Test folder layout, mocks, fixture factories, launch arguments, anti-patterns → `testing.md` (`#testing`)
- CI jobs, hooks, lint tooling, release flow → `enforcement-chain.md` (`#enforcement-chain`)

## 1. Every behavioural change ships a test in the same change

A change that alters observable behaviour is not complete until a test covering that behaviour
exists and passes. The test lands in the **same change** as the code — never deferred to a
follow-up ticket.

**Observable behaviour** is anything a user or a caller can see: rendered output, enabled/disabled
state, navigation destination, emitted state, what gets encrypted, persisted, audited, or exported,
and when the app locks.

## 2. Which layer gets which kind of test

| What changed | Test kind | Where |
|---|---|---|
| ViewModel · Repository · Coordinator · Security (cipher, key store, lock, pasteboard, eraser) · any logic layer | XCTest (unit) | `MedVaultTests/` |
| **Behaviour of a view** — disabled state, hit testing, gesture wiring, conditional rendering, which screen a tap lands on | XCUITest | `MedVaultUITests/` |
| A new or changed critical user journey | XCUITest flow | `MedVaultUITests/Flows/` |

The middle row is the one that gets skipped, so state it plainly: **no ViewModel test can observe
view-layer behaviour.** If the defect is in the view — a wrong `disabled` condition, a gesture wired
to nothing, a branch that renders the wrong subview — a unit test on the ViewModel passes while the
bug ships. That case routes to XCUITest or it is untested.

## 3. A regression fix ships a test that fails without the fix

For any bug, defect, or regression, the test **is** the deliverable that proves the fix. It must:

- fail against the unfixed code, and
- pass against the fixed code, with its expectations **unaltered**.

Never weaken, skip, disable, or delete an existing test to make a fix go green — fix the production
source. If an existing test cannot pass without changing its expectations, stop and report the
conflict instead of editing it. Full rules: `testing.md` §10. No Xcode template UI tests are excluded
in this project (`testing.md` §2.4); never add an exclusion on your own.

**A fix must also not break what was working.** Name what has to stay the same and cover it — a fix
that resolves the reported bug while silently changing adjacent behaviour is not a fix. In practice
that means three sets of tests: the bug reproduces before the fix, the fix resolves it, and the
untouched behaviour around it still holds.

When the work runs as a **Bugfix Spec**, that structure is the spec's own: `bugfix.md` states Current,
Expected, and **Unchanged** Behavior, and the three test categories follow from it (see §6). On a
plain chat fix, you state the unchanged set yourself and cover it with the same three sets.

## 4. "No test needed" is a narrow exception

A change needs no test only when it alters **no observable behaviour**: documentation, comments,
formatting, pure renames, dead-code removal, or test-only edits.

Diff size is not the criterion. A one-character change that alters what the UI does is not exempt.
Judge by behaviour, never by how small or local the edit looks.

If the test targets do not exist on disk yet, creating them is the **first task of the change**, not
a reason to skip the test. "There is no test target" is never a sufficient reason to ship untested
behaviour — see `testing.md` §1.

## 5. Definition of Done

A change is done only when:

1. Implementation complete against its ticket.
2. **Tested per §1–§4** — unit tests for the logic layers, XCUITest for new critical flows and for
   view-layer behaviour, and for a bug the regression test from §3.
3. Local chain green: today build + test; plus lint and commit-message checks once installed (`#enforcement-chain`).
4. **Spec compliant** (when built via a spec): every task in `tasks.md` implemented, and no code
   changed outside the spec's tasks.
5. All CI jobs green (`#enforcement-chain` for the job list; applies once the GitHub Actions workflow exists).
6. One approval, all review threads resolved.
7. Squash-merged into `develop`, source branch deleted.
8. Verified on the QA build, signed off.

Items **1–3 are the implementation-time gate** — they are your responsibility before you report work
complete, on every change, spec or not. Items 4–8 are the merge-time gate and are covered by
`enforcement-chain.md`. A change that touches PHI handling also updates its row in
`hipaa-compliance.md` §7.

## 6. Most work here has no spec — the contract is the same

No custom agents are installed in this project, so there is no `task-agent-routing.md`; the spec
policy lives here.

**When a spec is created.** The Spec Workflow applies to only three things: tracker-sourced work
(this project has **no tracker**, so this trigger cannot fire), an **explicit request for a spec**, or
a Step 6.5 architecture revamp. A spec *type* comes from what the request actually is, not a type
field: a defect takes **Bugfix Spec** even when described as a task.

| Request is… | Spec type |
|---|---|
| A defect, regression, or existing behaviour that is wrong | **Bugfix Spec** — `bugfix.md` with Current / Expected / **Unchanged** Behavior |
| New functionality or a substantial enhancement | **Feature Spec, Design-First** (High-Level); **Requirements-First** when the technical approach is genuinely open |
| Small, well-defined, low-risk non-defect change | **Quick Spec** (still a spec, not Inline Execution) |
| Architecture revamp (Step 6.5) | **Feature Spec, Design-First** |

Decision order: path → revamp → bug fix → feature → quick → inspect if ambiguous. Spec headings follow
`tech.md` → `## Spec Document Format`.

**Everything else — ordinary chat requests — is Inline Execution, the normal path here, not an
exception**, and it carries the **same** obligation. There is no lighter contract for work that
arrived without a spec. A chat request is never turned into a spec on your own; you may offer one.

Two things differ, and only two:

- **When the suite runs.** In a spec: once, in a dedicated end-of-spec task (plus the sanctioned
  exceptions in `testing.md` §4.1 and §10.4). On a plain request: once at the end of the request,
  after the code and its tests are in place — scope it with `-only-testing:` when only part of the
  suite is relevant.
- **How every run is done, in both cases:** on the simulator `platform=iOS Simulator,name=iPhone 17,OS=26.5`,
  with `-parallel-testing-enabled NO`, following `testing.md` §2.1–§2.2 (check the simulator is
  installed, boot it, run in the background with a log and `-resultBundlePath`, watch the log,
  report counts from `xcresulttool`). Never `-quiet`, never pipe `xcodebuild` into `tail`.
- **What runs after you.** A spec triggers whatever completion-gate hooks are installed (review,
  test, compliance). A plain request triggers **nothing** — no gate will catch a missing test, so
  items 1–3 above are the whole of the enforcement. Apply them deliberately.

Never scatter a suite run across every subtask.

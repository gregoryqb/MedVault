---
inclusion: auto
name: enforcement-chain
description: CI gates, lint, pre-commit/pre-push, quality gates, and merge checks. Use when implementing a ticket or feature, finishing a change, judging whether a change is complete, before reporting work as done, when running CI, or when checking a change is ready to merge. Do not use when creating or editing a spec.
---

# Enforcement Chain — MedVault

Every change to the MedVault iOS client passes through the same ordered set of gates. No feature
is "done" until it has cleared the chain through merge to `develop`. Complements `git-strategy.md`.

**The Definition of Done is in `completion-policy.md` §5** (always-on), not in this file — see §5 below
for why, and for which gate here backs each DoD item. This file owns the pipeline: what runs, where,
and in what order.

## 0. Current state vs. recommended

| Gate | Today | Recommended next step |
|---|---|---|
| Format / lint | **None installed** (no SwiftLint, no SwiftFormat) | Add SwiftLint (`brew install swiftlint`, commit `.swiftlint.yml`), then wire `swiftlint --strict` into pre-commit and CI |
| compile | `xcodebuild build -scheme MedVault` — **active local gate** | — |
| test | `xcodebuild test …` (§2) — **active local gate** | — |
| dead-code | None | Optional: Periphery once the codebase grows |
| commit message | Convention only (`git-strategy.md` §3) | Optional: commitlint `commit-msg` hook |
| CI | None yet — GitHub repository not created | Add a GitHub Actions workflow with `build` + `test` jobs once the repo exists, then `lint` when SwiftLint is added |
| Distribution | None | Fastlane `beta` → TestFlight when distribution starts |

Until the recommended tools are installed, the **local gates are build + test**. Do not report a lint
or dead-code gate as passed when the tool is not installed; say it is not set up.

## 1. The Chain (target state)

```
Code saved          (recommended) SwiftLint --fix / formatter on save
      ↓
git commit          (recommended) pre-commit: lint · compile
                    (recommended) commit-msg: commitlint
      ↓
git push            build + full test suite (XCTest + XCUITest) — active today, run manually
      ↓
Pull Request → develop  GitHub Actions CI checks execute for the PR (once the workflow exists)
      ↓
GitHub Actions      build · test   (+ lint once SwiftLint is added)
      ↓
Peer review         1 approval required, all threads resolved
      ↓
Merge to develop    (recommended) Fastlane → TestFlight (QA)
      ↓
QA sign-off         Team verifies the QA build before a release PR is opened
      ↓
PR: develop → main  Same CI gate runs again — all jobs must pass
      ↓
Merge to main       Tag vX.Y.Z · (recommended) Fastlane → App Store
```

## 2. Stage → Tool Mapping

| Stage | iOS (Swift / Xcode) |
|---|---|
| **On save** | (recommended) SwiftLint `--fix` |
| **lint** | (recommended) `swiftlint --strict` |
| **compile** (typecheck) | `xcodebuild build -scheme MedVault -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5'` |
| **test** | `xcodebuild test -scheme MedVault -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5' -parallel-testing-enabled NO -resultBundlePath <path>.xcresult` — XCTest + XCUITest, run serially. Locally, run it per `testing.md` §2.2 (booted simulator, background run with a log, counts from `xcresulttool`) |
| **commit message** | (recommended) commitlint (`commit-msg` hook) |
| **distribute** | (recommended) Fastlane `beta` → TestFlight, `release` → App Store |

Rules:
- The **same commands** run locally and in CI.
- Once a gate is installed it is blocking, not advisory.

## 3. Gate Details

### 3.1 On save (editor)
Recommended: format-on-save with a committed config once SwiftLint/SwiftFormat is added.

### 3.2 `pre-commit`
Recommended: lint + compile, target under ~60s. Today: run `xcodebuild build` before committing.

### 3.3 `commit-msg`
Recommended: commitlint enforces Conventional Commits. Today: follow `git-strategy.md` §3 by hand.

### 3.4 `pre-push`
Runs the full XCTest + XCUITest suite (per `testing.md` §2.2). Red suite blocks the push.

### 3.5 GitHub Actions (pull request)
To be added once the GitHub repository exists. Required jobs:

| Job | Purpose |
|---|---|
| `build` | `xcodebuild build -scheme MedVault` |
| `test` | Full XCTest + XCUITest suite |
| `lint` | `swiftlint --strict` (after SwiftLint is added) |

The workflow must not upload real medical data, and test artifacts must contain fixture data only.

### 3.6 Peer review
1 approval, all threads resolved, green CI. Reviewers check new PHI fields or SDKs against
`hipaa-compliance.md` §7.

### 3.7 Merge to `develop` → QA
Squash merge. (Recommended) Fastlane `beta` → TestFlight.

### 3.8 QA sign-off
Verified on the QA build. No release PR without it.

### 3.9 Release
`develop` → `main` re-runs all jobs. On merge: tag + (recommended) Fastlane `release` → App Store.

## 4. CI/CD Pipeline (target)

```
                 pull_request → develop | main
                              │
        ┌─────────────────────┼─────────────────────┐
        ▼                     ▼                     ▼
┌───────────────┐     ┌───────────────┐     ┌───────────────┐
│     build     │     │     test      │     │ lint (later)  │
├───────────────┤     ├───────────────┤     ├───────────────┤
│ xcodebuild    │     │ xcodebuild    │     │ swiftlint     │
│   build       │     │   test        │     │   --strict    │
│ -scheme       │     │  (XCTest +    │     │               │
│  MedVault     │     │   XCUITest)   │     │               │
└───────────────┘     └───────────────┘     └───────────────┘
                 Every job must be green ↓

  develop merge → (recommended) Fastlane `beta` → TestFlight (QA)
  main merge    → tag vX.Y.Z → (recommended) Fastlane `release` → App Store
```

Notes:
- Jobs require a macOS runner with Xcode 26.5 (iOS 26.0 deployment target) and an iOS 26.5 simulator runtime.
- Release PR re-runs the identical pipeline against merged state.

## 5. Definition of Done

**The Definition of Done lives in `completion-policy.md` §5, which is always-on.** It is not repeated
here, and must not be re-inlined — two copies will drift, and the copy in this file would be the one
that fails to load.

The reason it was moved: this file is `inclusion: auto`, so it only loads when the request matches its
description. The DoD is the completion contract for **every** change, including requests that never
mention CI or merging, so it cannot depend on a description match. `completion-policy.md` is in
context on every turn.

What this file still owns, from the DoD's perspective:

| DoD item (in `completion-policy.md` §5) | Where the detail lives |
|---|---|
| 2 — tested per the test obligation | `completion-policy.md` §1–§4; structure and fixtures in `testing.md` |
| 3 — local chain green | §0 and §3.1–§3.4 above (today: build + test) |
| 4 — spec compliant | Spec compliance check at the end of the spec. A missing task, or an unexplained out-of-scope change, means the spec is **not** done |
| 5 — CI jobs green | §3.5 and §4 above (once the workflow exists) |
| 6 — approval, threads resolved | §3.6 above |
| 7 — merged to `develop` | §3.7 above |
| 8 — QA sign-off | §3.8 above |

Items 1–3 are the **implementation-time** gate — owed on every change before the work is reported
complete. Items 4–8 are the **merge-time** gate this chain enforces.

## 6. When Adding a New Tool

- Add to the matching stage, not a new stage.
- Wire into both the local hook and the CI job in the same PR.
- Never add a gate that cannot fail.
- A tool that is a third-party package or service needs a vendor review first (`hipaa-compliance.md` H-AS-04);
  dev-only tools that never ship in the app (SwiftLint) do not receive PHI.

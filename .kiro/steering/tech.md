---
inclusion: always
---

# MedVault — Tech Stack

HIPAA: enabled (see hipaa-compliance.md)

## 1. Language and Runtime

| Item | Value |
|---|---|
| Language | Swift 6 (language mode 6, default actor isolation `MainActor`) |
| UI | SwiftUI, hosted in `UIHostingController` by Coordinators |
| App lifecycle | UIKit: `AppDelegate` (`@main`) + `SceneDelegate`; root window is `ActivityTrackingWindow` |
| Deployment target | iOS 26.0 |
| Xcode | 26.5 |
| Devices | iPhone |

## 2. Architecture

**MVVM + Repository + Coordinator** (catalog pattern). Details in `architecture.md`; folders in
`structure.md`. Layering: View → ViewModel → Repository → Local DataSource, with the Security layer
(`Core/Security`) composed by the Repository.

## 3. Dependencies

**None.** No Swift packages, no CocoaPods, no third-party SDKs. Apple frameworks only:

| Framework | Use |
|---|---|
| SwiftUI, UIKit | UI, lifecycle, navigation |
| SwiftData | Local store |
| CryptoKit | AES-GCM encryption |
| Security | Keychain key storage |
| LocalAuthentication | Face ID / Touch ID / passcode |
| PDFKit / UIGraphicsPDFRenderer | PDF export |

Adding any dependency requires a vendor review first (`hipaa-compliance.md` H-AS-04).

## 4. Persistence

- SwiftData local store. `PersistedRecord` holds the record ID, timestamps, and **one AES-GCM sealed
  payload** of all record fields. The record ID is bound as authenticated data, so swapping or
  altering a payload fails decryption (`AppError.integrity`).
- 256-bit symmetric key generated on first use and stored in the Keychain with
  `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.
- Store directory uses `FileProtectionType.complete` and is excluded from backup
  (`isExcludedFromBackup`).
- Encrypted local audit log (`PersistedAuditEvent`): view, create, update, delete, export, erase,
  unlock, integrity-failure. Record IDs only, never contents.
- "Erase all data" deletes the store, the audit log, and the Keychain key.

```swift
let sealed = try AES.GCM.seal(plaintext, using: key,
                              authenticating: Data(record.id.uuidString.utf8))
```

## 5. Authentication and Session

- Device-owner authentication via `LAContext` (`.deviceOwnerAuthentication`). No accounts.
- If `canEvaluatePolicy` reports no passcode, the app refuses to store records.
- Auto-lock after 5 minutes of inactivity (touches reported by `ActivityTrackingWindow`) and
  immediately on entering the background. Locking resets the navigation stack.
- Privacy cover in the app switcher; content hidden while `UIScreen` is captured.
- Pasteboard: in-app copies are rewritten `localOnly` with a 2-minute expiry.
- PDF export requires re-authentication; temp file uses complete file protection and is deleted
  when the share sheet closes; export is audited.

## 6. Networking

**No network.** MedVault makes no network calls of any kind.

Rules:
- Do not add `URLSession`, `Network`, WebKit, or any package that opens connections.
- App Transport Security stays at its strict defaults; never add `NSAppTransportSecurity` exceptions.
- No analytics, crash-reporting, or remote-config services.
- `api-integration.md` is intentionally not generated. A network feature would need a new product
  decision and a HIPAA re-check (H-TS-08).

## 7. Dependency Injection

Manual constructor injection via a `Dependencies` struct built in `SceneDelegate`. With the
`-ui-testing` launch argument (DEBUG only) it uses an in-memory store, an in-memory key store, and a
stub authenticator.

## 8. Testing

| Kind | Framework | Target |
|---|---|---|
| Unit | XCTest | `MedVaultTests` |
| UI | XCUITest | `MedVaultUITests` |

- Scheme: `MedVault`. Destination: `platform=iOS Simulator,name=iPhone 17,OS=26.5`. Parallel testing off.
- No Xcode template UI tests are excluded (no skip flags).
- UI tests type only through the shared focus-based helper `typeTextRobustly(_:app:)` in `MedVaultUITests/Helpers/UITestSupport.swift`; never wait on or assert the software keyboard (`app.keyboards…exists`), which is hidden when the simulator's hardware keyboard is connected. New text-entry UI tests are run with Connect Hardware Keyboard on and off. Details: `testing.md` §5.1 (`#testing`).
- Run procedure: `testing.md` §2.2. Test obligation and Definition of Done: `completion-policy.md`.

## 9. Code Quality

- No lint or format tools installed yet. Recommended: add SwiftLint (`enforcement-chain.md` §0).
- Compiler warnings are treated as defects; Swift 6 strict concurrency stays on.
- No `print`/`NSLog` of record fields; use `Logger` with `.private` for anything user-derived.

## 10. CI/CD

GitHub Actions. The workflow (`build` + `test` jobs) is added once the GitHub repository exists.
See `enforcement-chain.md`.

## 11. Build Configuration

- Debug and Release (Xcode defaults). No xcconfig files yet.
- Info.plist is generated from build settings. Entitlements: `MedVault.entitlements` (repo root).
- The `-ui-testing` code path is compiled only in Debug (`#if DEBUG`).

## 12. Source Control

Git, hosted on GitHub. Integration branch `develop`, release branch `main`, Conventional Commits,
branch names like `feature/MV-1-record-list`. Details: `git-strategy.md`.

## GitHub access

Method: **Manual**. Chosen at setup and locked.
Repository: `<owner>/<repo>` — not created yet — fill in when the repo exists. Roles: repository and pull requests.

Rules:
- Use only this method for GitHub. Do not suggest, configure, or ask about any other GitHub access method. Change it only if the user explicitly asks.
- If a GitHub call fails, report it with the fix for this method (CLI: `gh auth login`; REST: check `GITHUB_TOKEN`) and continue without that step.
- Tokens stay in the `gh` login or the shell environment. Never write or print them.

### GitHub commands

Manual — print, for the user to do in the browser:
- PR: source branch, target branch, title, and description, ready to paste.

`git push`, `git fetch`, and branches use the local `git` CLI with the user's own git credentials.

## 13. IDE Setup

- Xcode 26.5 with the iOS 26.5 simulator runtime and an `iPhone 17` simulator installed.
- Kiro steering in `.kiro/steering/`.

## 14. Steering map

| File | Inclusion | When it loads | `#` to force |
|------|-----------|---------------|--------------|
| `product.md`, `tech.md`, `design.md`, `architecture.md`, `structure.md` | always | Every chat and spec | — |
| `completion-policy.md` | always | Every chat and spec — including spec creation | — |
| `hipaa-compliance.md` | always | Every chat and spec | — |
| `testing.md` | fileMatch | Test files in context | `#testing` when authoring test tasks or running the suite |
| `git-strategy.md` | auto | Commits, branches, PRs/MRs | `#git-strategy` |
| `enforcement-chain.md` | auto | CI pipeline, merge gates | `#enforcement-chain` |

`api-integration.md` (no API) and `backlog.md` (no tracker) are intentionally not generated.

During spec creation you do not need the **reference** files — the git workflow in `git-strategy.md`,
the CI pipeline in `enforcement-chain.md`, or the folder/fixture detail in `testing.md`. That is about
volume, not about obligation: the **test obligation and the Definition of Done still apply while a
spec is being written**, and they load from always-on `completion-policy.md`. A `tasks.md` that plans
behavioural changes with no test-authoring tasks and no end-of-spec suite run is wrong, whether or
not `testing.md` was in context. Pull `#testing` when a spec genuinely needs folder layout or fixture
conventions.

**This table is about *inclusion*, not *whether a file is written*.** `git-strategy.md`,
`enforcement-chain.md`, and `testing.md` are always written; they just load conditionally.

## Testing Task Policy in Specs

- Per-task testing tasks create test classes/files only (test cases, mocks, fixtures, factories). They do NOT run `xcodebuild test`.
- The full test suite runs exactly once, in a single dedicated task placed after all development and test-authoring tasks, just before the final review and compliance tasks.
- Every spec ends with two verification tasks: a final review task, then a spec-compliance task (verify all tasks implemented and no out-of-band changes; FAIL = spec not complete).
- No mid-spec, per-subtask test execution.

## Spec Document Format

Applies to every spec type, Quick Spec included. Use these headings exactly so Kiro's spec validator shows no warnings:

- `tasks.md`: `# Implementation Plan: <Feature>`, `## Overview`, `## Tasks` (checkbox lines `- [ ] N.` / indented `- [ ] N.M`, never `## Task N` headings), `## Notes`, then `## Task Dependency Graph` holding one `json` block `{ "waves": [ { "id": 0, "tasks": ["1.1"] }, ... ] }` that lists every task once, with the test-run, review, and compliance tasks as the last three waves. **Bugfix Spec `tasks.md` omits the Task Dependency Graph** (Kiro rejects it there).
- `requirements.md`: `# Requirements Document`, `## Introduction`, `## Glossary`, `## Requirements`, then `### Requirement N: Title` blocks, each with a `**User Story:**` line and `#### Acceptance Criteria`.
- `bugfix.md`: `## Introduction`, `## Bug Analysis`, `### Current Behavior (Defect)`, `### Expected Behavior (Correct)`, `### Unchanged Behavior (Regression Prevention)`; no design sections.
- `design.md` (Feature): `## Overview`, `## Architecture`, `## Components and Interfaces`, `## Data Models`, `## Correctness Properties`, `## Error Handling`, `## Testing Strategy`. (Bugfix): `## Overview`, `## Glossary`, `## Bug Details`, `## Expected Behavior`, `## Hypothesized Root Cause`, `## Correctness Properties`, `## Fix Implementation`, `## Testing Strategy`. Each property is `### Property N: Title` with a `**Validates: Requirements X.Y**` line.

If the `validate_spec_format` tool is available, run it on each spec document after writing it and fix every reported issue.

## Anti-Patterns

- Adding a Swift package or SDK without a vendor review.
- Any network call, web view, or ATS exception.
- Storing record fields outside the encrypted payload (`UserDefaults`, file caches, logs, notifications).
- Reading the Keychain or `LAContext` from a ViewModel or View.
- Compiling `-ui-testing` behaviour into Release builds.

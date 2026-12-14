---
inclusion: fileMatch
fileMatchPattern:
  - "**/*Tests.swift"
  - "**/*UITests.swift"
  - "**/*Test.swift"
  - "**/*.xctestplan"
  - "**/Mocks/**/*.swift"
  - "**/Fixtures/**"
---

# MedVault — Testing

Owns project-specific testing targets, fixtures, critical UI flows, and test infrastructure.
General testing standards (what gets tested, naming, mocks, async patterns) live in the global
`testing_global` steering. This file covers what is specific to the MedVault project.

> **This file is `inclusion: fileMatch` on test artifacts — it loads only when a test file is already
> in context.** It is therefore *reference material*, not the policy. **When** a change needs a test,
> which layer gets which kind of test, and what "done" means live in `completion-policy.md`, which is
> always-on. Nothing in this file may be read as making a test optional; if the two ever appear to
> conflict, `completion-policy.md` wins.

## 1. Test Targets

| Target | Type | Contents |
|--------|------|----------|
| `MedVaultTests` | XCTest (unit) | ViewModel tests, Repository tests, Security tests (cipher, key store, lock, pasteboard, eraser), Coordinator tests |
| `MedVaultUITests` | XCUITest (UI) | Critical user flow tests only |

Both targets run in the same `xcodebuild test -scheme MedVault` invocation.

### 1.1 Current state of the targets — record facts, not aspirations

This section states **what is true on disk right now**. It is not a proposal.

- At the time this file was written (setup Step 4, 2026-12-08), `MedVault.xcodeproj` and both test
  targets were **being created in the same setup run** and were not yet on disk. Creating them is
  part of that first change, not a deferred task.
- **Whoever first edits this file after the project exists** replaces this bullet list with the facts:
  both targets exist; whether they are wired via `PBXFileSystemSynchronizedRootGroup`
  (folder-synchronized — new test files under `MedVaultTests/` or `MedVaultUITests/` compile
  automatically, no `project.pbxproj` edit) or via explicit `PBXBuildFile` / `PBXFileReference`
  entries (each new test file must be added to the target); and that both are in the **MedVault**
  scheme's test action. Verify by searching `project.pbxproj` for `PBXFileSystemSynchronizedRootGroup`.

**Maintenance rule for whoever edits this file.** Keep this section describing reality. Never write
"no test target exists yet", "this is the recommended structure to adopt", or "to be created" about a
target that does exist — a later reader takes that as permission to skip tests, or burns time
re-deriving the wiring.

If a target genuinely does not exist, say that, and say that **creating it is the first task of the
next change that needs it** — not that testing is deferred. See `completion-policy.md` §4.

## 2. Xcode Scheme

- Scheme name: **MedVault**
- Test action includes both `MedVaultTests` and `MedVaultUITests`
- Simulator destination: `platform=iOS Simulator,name=iPhone 17,OS=26.5` (deployment target: iOS 26.0; chosen at setup by the rule in §2.1)
- Parallel testing: **off for every run**, set on the command line with
  `-parallel-testing-enabled NO`. This overrides the scheme's `parallelizable` setting and any test
  plan. With parallel testing on, `xcodebuild` clones the simulator and boots each clone; for UI
  tests that multiplies cold boots and app launches and makes UI tests time out. Never drop the flag
  from a test command.

Every test command in this project (spec test task, test gate hook, revamp baseline) uses this
destination and the run procedure in §2.2. Never hard-code a device name anywhere else.

### 2.1 Keeping the destination valid

Simulators come and go with Xcode updates, so check before every test run that the destination
above is still installed: in `xcrun simctl list devices available -j`, the runtime key
`com.apple.CoreSimulator.SimRuntime.iOS-<major>-<minor>` for its `OS` must contain a device with its
`name`. If it does not, or the destination is marked `UNRESOLVED`, choose a replacement with the
same rule setup used:

1. Keep only iOS runtimes whose version is **≥ iOS 26.0**, and take the **lowest**
   of them (closest to the oldest OS the app supports).
2. On that runtime, prefer the newest standard iPhone model (e.g. `iPhone 17` over `iPhone 17 Pro`,
   `iPhone Air`, or `iPhone 16e`); if there is none, take any iPhone.
3. Write it as `platform=iOS Simulator,name=<device name>,OS=<runtime version>`. Use the name and
   OS, never a device UDID: this file is committed and UDIDs differ per machine.
4. Update the destination line above and tell the user what changed and why.

If no installed runtime is at or above the deployment target, **stop and report** instead of
running: the deployment target, the installed iOS runtimes, and how to add one (Xcode → Settings →
Components, or `xcodebuild -downloadPlatform iOS`). Never fall back to a simulator below the
deployment target; the app cannot be installed on it, so the run can only fail.

### 2.2 Running the suite

Never pipe `xcodebuild` into `tail`/`head` and never pass `-quiet`. Both hide all output until the
process exits, so a long run looks hung, and a run that hits a time limit leaves nothing behind.
Every run follows these steps. Separate shell calls do not share variables, so write the literal
run path into each command rather than reusing `$RUN`.

1. **Check the destination** (§2.1).
2. **Pick a run path** and create the results folder:
   ```bash
   mkdir -p .kiro/test-results
   [ -f .kiro/test-results/.gitignore ] || printf '*\n' > .kiro/test-results/.gitignore
   echo ".kiro/test-results/<label>-$(date +%Y%m%d-%H%M%S)"
   ```
   `<label>` names the run: the spec name, `gate-<spec-name>`, `baseline-1`, and so on. The folder
   ignores itself, so hooks that run `git add -A` never commit logs or result bundles. Each run gets
   a new timestamp because `-resultBundlePath` fails when the bundle already exists.
3. **Boot the simulator and wait for it.** Find the device's UDID in
   `xcrun simctl list devices available -j` (under the destination's runtime key, matching its
   `name`; if two devices share the name, take the first, which is the one `xcodebuild` uses),
   then run `xcrun simctl bootstatus <UDID> -b`. It boots the device if needed and returns
   once it is ready, so boot time is not mistaken for a hung test run.
4. **Start the run in the background, writing to a log:**
   ```bash
   nohup sh -c 'xcodebuild test -project MedVault.xcodeproj -scheme MedVault -destination "platform=iOS Simulator,name=iPhone 17,OS=26.5" -parallel-testing-enabled NO -resultBundlePath "<run>.xcresult" <extra flags>; echo "XCODEBUILD_EXIT=$?"' > "<run>.log" 2>&1 &
   ```
   Add any scoping flags (`-only-testing:` …) in place of `<extra flags>`. No template tests are
   excluded in this project (§2.4), so there are no skip flags to keep. If you have a
   background-process tool, you may start the same command with it instead of `nohup … &`. The final
   `XCODEBUILD_EXIT=<code>` line marks the end of the run and records its exit code.
5. **Watch the log while it runs.** Every 30–60 seconds, read the end of the log
   (`tail -n 20 "<run>.log"`; reading the log file is fine, the rule above is about piping
   `xcodebuild` itself). Tell the user where the run is: building, or the latest
   `Test Case … passed/failed` line. The run is finished when `XCODEBUILD_EXIT=` appears.
   If the log has not grown for **10 minutes**, treat the run as stuck: stop it
   (`pkill -f "<run>.xcresult"`), report the log path and its last 30 lines, and stop. Do not
   restart it in a loop.
6. **Read the counts from the result bundle:**
   ```bash
   xcrun xcresulttool get test-results summary --path "<run>.xcresult" --compact
   ```
   Report `totalTestCount`, `passedTests`, `failedTests`, `skippedTests`, and the `testName` and
   `failureText` of each `testFailures` entry. If there is no bundle (the build failed before any
   test ran), report the first `error:` lines from the log instead.
7. **Decide and report.** The run passes only when `XCODEBUILD_EXIT=0` and `failedTests` is 0.
   Always report the log and result bundle paths with the counts, and keep both files.

### 2.3 Recording end-of-spec runs so the Test Gate can reuse them

If a spec-complete Test Gate hook is installed, it runs the full suite when a spec completes. If the
spec's own end-of-spec runs already passed on exactly the same code, the gate reuses their result
instead of running everything a second time. This only works if those runs leave a record, so the
**spec's test task** and, in an architecture-revamp spec, the **XCUITest regression-verification
task** do this around their **final** run (the one after any fixes):

1. **Fingerprint the code just before starting the run** (before §2.2 step 4). This records the
   exact content tested, including uncommitted and new files, and is unaffected by later commits of
   that same content:
   ```bash
   rm -f .kiro/test-results/.fp-index && GIT_INDEX_FILE=.kiro/test-results/.fp-index git read-tree HEAD && GIT_INDEX_FILE=.kiro/test-results/.fp-index git add -A && GIT_INDEX_FILE=.kiro/test-results/.fp-index git write-tree && rm -f .kiro/test-results/.fp-index
   ```
   The printed hash is the fingerprint. The temporary index lives in the ignored results folder, and
   the real git index is not touched.
2. **After §2.2 step 7, write or update `.kiro/test-results/runs-<spec-name>.json`**, keeping any
   entry already there under the other key:
   ```json
   { "suite":      { "status": "pass", "scope": "full", "fingerprint": "<hash>", "resultBundle": "<run>.xcresult", "log": "<run>.log", "at": "<ISO-8601>", "total": 0, "passed": 0, "failed": 0, "skipped": 0 },
     "regression": { "status": "pass", "scope": "ui",   "fingerprint": "<hash>", "resultBundle": "<run>.xcresult", "log": "<run>.log", "at": "<ISO-8601>", "total": 0, "passed": 0, "failed": 0, "skipped": 0 } }
   ```
   - `suite` is the spec's test task. Its `scope` is `full` normally, and `non-ui` in an
     architecture-revamp spec, where that task skips the UI target.
   - `regression` exists only in a revamp spec. Its `scope` is `ui`.
   - Record a failed run too, with `"status": "fail"`. The gate never reuses a failure.

The record is a convenience, never a pass by itself. A missing or malformed record just means a rerun.

### 2.4 Excluded Xcode template tests

Skip flags applied to every test run: none (empty — nothing is excluded).

| Excluded test | Why | Decision |
|---|---|---|

No Xcode template UI tests were excluded at setup. Rules:
- **Never add a test to this list on your own.** If you find an unedited Xcode template test
  (for example `testExample` or a launch-tests class that asserts nothing), tell the user and add it
  only if they agree.
- The "never weaken, skip, or delete an existing test" rule (§10, `completion-policy.md`) applies to
  every test in full.

## 3. Test File Placement

```
MedVaultTests/
├── Helpers/
│   ├── Mocks/
│   │   ├── MockRecordsRepository.swift
│   │   ├── MockAuditRepository.swift
│   │   ├── MockDeviceAuthenticator.swift
│   │   ├── InMemoryKeyStore.swift
│   │   ├── SpyNavigationController.swift
│   │   └── ...
│   └── Extensions/
│       ├── MedicalRecord+Fixture.swift
│       └── XCTestCase+Helpers.swift
├── ViewModels/
│   ├── RecordListViewModelTests.swift
│   ├── RecordEditorViewModelTests.swift
│   ├── ExportViewModelTests.swift
│   ├── LockViewModelTests.swift
│   └── ...
├── Repositories/
│   ├── RecordsRepositoryTests.swift
│   └── AuditRepositoryTests.swift
├── Security/
│   ├── RecordCipherTests.swift          # round-trip, tamper detection, wrong record ID
│   ├── AppLockControllerTests.swift     # 5-min timeout, background lock
│   ├── PasteboardGuardTests.swift
│   └── DataEraserTests.swift
└── Coordinators/
    ├── AppCoordinatorTests.swift        # lock tears down the stack
    └── RecordsCoordinatorTests.swift

MedVaultUITests/
├── Helpers/
│   ├── XCUIApplication+Launch.swift
│   └── UITestSupport.swift          # shared text-entry / keyboard helpers (§5.1)
├── Flows/
│   ├── UnlockFlowTests.swift
│   ├── RecordCRUDFlowTests.swift
│   ├── SearchFilterFlowTests.swift
│   ├── ExportFlowTests.swift
│   └── EraseAllDataFlowTests.swift
└── Pages/
    ├── LockPage.swift
    ├── RecordListPage.swift
    └── RecordEditorPage.swift
```

There are no JSON fixtures or DTO tests: MedVault has no API.

## 4. Critical UI Flows (XCUITest)

These flows require XCUITest coverage. Each maps to a user journey, not a screen.

| Flow | What it proves |
|------|---------------|
| Unlock | Lock screen shows on launch; authenticating (stub) lands on the record list |
| Add / edit / delete record | A new record appears in the list; edits show on detail; delete removes it |
| Search and type filter | Typing a query or picking a type narrows the list; clearing restores it; empty result shows the empty state |
| Export PDF | Export requires re-authentication and presents the share sheet |
| Erase all data | After confirmation the list is empty and the app returns to a fresh state |
| Settings | Privacy notice and activity log screens open from Settings |

Add to this list as new critical journeys are specced.

### 4.1 Regression baseline for architecture revamps and wide changes

Any **architecture revamp** plus any shared-layer refactor (persistence, security layer, DI/composition
root, navigation) is at risk of silently breaking an already-working feature. Unit tests authored
inside such a spec protect the *new* code; they do not prove the *existing user-facing behavior*
survived. XCUITests do. An architecture revamp **always** gets this baseline.

For these changes the project uses a **capture-then-verify** safety net:

1. **Capture a baseline first.** Before the change begins, author XCUITest flow tests in
   `MedVaultUITests/Flows/` for every feature tied to the affected files (happy path + primary
   error path). Run them with `-only-testing:MedVaultUITests`, per §2.2, and confirm they are
   **green on the current code**. Never carry a red baseline forward. Commit the baseline tests on their own.
2. **Verify after.** When the change is complete, re-run exactly those baseline flows with the same
   command and destination (§2.2). Every flow that was green before must be green again. A
   previously-passing flow that now fails is a regression that **blocks completion**. Do not weaken
   or delete a baseline test to make it pass.

In a spec, `tasks.md` ends with a dedicated **XCUITest regression-verification task** placed after
the spec's test task and immediately before the review and spec-compliance tasks. In such a spec the
test task skips the UI target (`-skip-testing:MedVaultUITests`) because the regression task runs the
whole UI target next; together the two runs cover the full scheme once. Both are recorded per §2.3.

### 4.2 How to write an XCUITest that actually proves something

A UI test that cannot fail is worse than no test. These rules are mandatory for every XCUITest.

#### Page objects

Every flow test drives the app through a **page object** in `MedVaultUITests/Pages/`, never
through raw queries scattered across test methods.

```swift
struct RecordEditorPage {
    let app: XCUIApplication

    var titleField: XCUIElement { app.textFields["editor.title"] }

    func createRecord(title: String) {
        titleField.typeTextRobustly(title, app: app)   // §5.1, never tap() + typeText(_:)
        app.tapButtonTolerantOfKeyboard("editor.save")
    }
}
```

- One page object per screen. Element lookups live there; assertions live in the test.
- A page object exposes intent (`createRecord(title:)`), not keystrokes.

#### Identifier-only queries

Query **only** by `accessibilityIdentifier`. Never by visible label, index, or coordinates.

- Identifier namespace: `screen.element` (`records.list`, `lock.unlockButton`, `editor.save`).
- **If a required identifier is missing from the app, add it.** Setting an
  `accessibilityIdentifier` on an existing view is a sanctioned, minimal source change that belongs
  to the test task. Do **not** work around a missing identifier with a label query.
- If a flow needs a deterministic starting state, add a real reset hook behind the `-ui-testing`
  launch argument.

#### Deterministic launch

Launch through `launchForUITesting()` (§5) so every run uses the in-memory store, in-memory key
store, and stub authenticator. Never let a UI test depend on a prior test's leftovers or on
test-execution order.

#### Every test makes one real, unconditional assertion

```swift
// Good — fails if the feature is broken.
func test_addRecord_appearsInList() {
    let app = XCUIApplication(); app.launchForUITesting()
    LockPage(app: app).unlock()
    app.buttons["records.add"].tap()
    RecordEditorPage(app: app).createRecord(title: "Flu shot")
    XCTAssertTrue(app.staticTexts["records.row.title"].waitForExistence(timeout: 5))
}
```

#### Banned patterns — a test using any of these does not count as coverage

| Banned | Why |
|---|---|
| `XCTSkip`, `XCTSkipUnless`, `XCTSkipIf` in a flow test | Converts a failure into a silent pass. |
| An assertion wrapped in `if` / `guard` | If the condition is false the test passes having asserted nothing. |
| An assertion that also holds when the feature did nothing — `XCTAssertTrue(app.exists)` | Passes against a completely broken feature. |
| "Still renders the same screen" standing in for a behavior check | Proves the app did not crash, not that the behavior is correct. |
| `sleep()` / fixed delays instead of `waitForExistence(timeout:)` | Flaky by construction. |
| Query by visible label, element index, or coordinates | Breaks on copy and layout changes; survives real regressions. |
| A test with no `XCTAssert*` at all | Not a test. |

When an assertion is genuinely impossible for a journey (for example the real Face ID prompt or the
system app-switcher snapshot), do **not** paper over it with a weak check — list it explicitly as
"not covered — reason", and cover the logic with unit tests.

## 5. Launch Arguments for UI Tests

UI tests launch the app with `-ui-testing`. In DEBUG builds only, this swaps in an in-memory SwiftData
store, an in-memory key store, and a stub authenticator that succeeds without Face ID / passcode:

```swift
extension XCUIApplication {
    func launchForUITesting() {
        launchArguments += ["-ui-testing"]
        launch()
    }
}
```

This ensures:
- UI tests never touch the real on-device store or the Keychain key
- Tests are deterministic and start empty
- The `-ui-testing` branch is compiled out of Release builds (`#if DEBUG`), so it can never bypass
  authentication in a shipped app

### 5.1 Text Entry & Keyboard Handling (XCUITest)

Every UI test that types into a field must work whether or not the software keyboard appears.

On the iOS Simulator, **I/O → Keyboard → Connect Hardware Keyboard** (⇧⌘K, stored per simulator
device, on by default on many Macs) hides the software keyboard. Text still arrives through the
hardware keyboard, so typing works, but a helper that waits for `app.keyboards.firstMatch.exists`
never sees a keyboard and stalls until its timeout, in every test that types. When moving from one
field to the next, the keyboard from the previous field is already on screen, so "keyboard exists"
is true even if the tap on the new field did not land.

Rules:

- **Type through one shared helper,** `typeTextRobustly(_:app:)`, in
  `MedVaultUITests/Helpers/UITestSupport.swift`. No bare `tap()` + `typeText(_:)` on text
  fields, and no per-suite copies of the helper.
- **Decide readiness by the field's own focus:** `hasKeyboardFocus == true`, polled with
  `XCTNSPredicateExpectation(predicate:object:)` on the field. Never use
  `app.keyboards.firstMatch.exists` as a readiness signal.
- **Skip the tap if the field already has focus.** Keep focus waits short: about 1 s per attempt, at
  most 3 attempts.
- **Keyboard dismissal is optional, never required.** `dismissKeyboardIfPresent()` is a no-op when
  no keyboard is shown. Never assert that a keyboard exists or disappears.
- **Taps after typing** (for example the Save button) go through `tapButtonTolerantOfKeyboard(_:)`:
  tap; if the button is still there and a keyboard is up, dismiss it and tap again.
- **Verify both keyboard modes** before merging a new text-entry UI test: run it once with Connect
  Hardware Keyboard on and once off (Simulator → I/O → Keyboard, or
  `defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false` with the Simulator
  app quit). Per-test duration should be about the same in both modes.
- **Bypass the lock UI in tests that are not about locking** via the stub authenticator behind
  `-ui-testing`.

```swift
// Correct
titleField.typeTextRobustly("Annual physical", app: app)

// Wrong — stalls when the software keyboard is hidden (hardware keyboard connected)
titleField.tap()
XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
titleField.typeText("Annual physical")
```

The shared helper, one copy in `MedVaultUITests/Helpers/UITestSupport.swift`:

```swift
import XCTest

extension XCUIElement {
    /// Taps a text field and types into it. Readiness is decided only by the field's own
    /// `hasKeyboardFocus`, never by the software keyboard being on screen (it is hidden when the
    /// simulator's hardware keyboard is connected, and already visible when moving between fields).
    func typeTextRobustly(
        _ text: String,
        app: XCUIApplication,
        attempts: Int = 3,
        focusTimeout: TimeInterval = 1
    ) {
        _ = waitForExistence(timeout: 10)
        for _ in 0..<max(1, attempts) {
            if hasKeyboardFocusNow { break }
            tap()
            if waitForKeyboardFocus(timeout: focusTimeout) { break }
        }
        typeText(text)
    }

    private var hasKeyboardFocusNow: Bool {
        (value(forKey: "hasKeyboardFocus") as? Bool) ?? false
    }

    private func waitForKeyboardFocus(timeout: TimeInterval) -> Bool {
        let focused = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "hasKeyboardFocus == true"),
            object: self
        )
        return XCTWaiter().wait(for: [focused], timeout: timeout) == .completed
    }
}

extension XCUIApplication {
    /// No-op when no keyboard is shown.
    func dismissKeyboardIfPresent() {
        guard keyboards.firstMatch.exists else { return }
        if keyboards.buttons["Return"].exists {
            keyboards.buttons["Return"].tap()
        } else if keyboards.buttons["Done"].exists {
            keyboards.buttons["Done"].tap()
        } else {
            coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        }
    }

    /// Taps a button that may be covered by the keyboard accessory bar.
    /// Pass the button's accessibilityIdentifier (§4.2, identifier-only queries).
    func tapButtonTolerantOfKeyboard(_ identifier: String) {
        let button = buttons[identifier].firstMatch
        _ = button.waitForExistence(timeout: 10)
        button.tap()
        if button.exists, keyboards.firstMatch.exists {
            dismissKeyboardIfPresent()
            button.tap()
        }
    }
}
```

The `keyboards` queries inside `dismissKeyboardIfPresent()` and `tapButtonTolerantOfKeyboard(_:)`
are the only sanctioned ones: they choose an optional dismissal step and never gate typing or an
assertion.

## 6. In-Memory SwiftData and Key Store for Tests

Repository tests use an in-memory `ModelConfiguration` and an in-memory key store, with the real
`RecordCipher`:

```swift
func makeInMemoryContainer() throws -> ModelContainer {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    return try ModelContainer(for: PersistedRecord.self, PersistedAuditEvent.self,
                              configurations: config)
}
```

Never touch the real Keychain item or the on-disk store from a unit test.

## 7. Fixture Factories

Domain models have `.fixture()` factory methods:

```swift
extension MedicalRecord {
    static func fixture(
        id: UUID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        type: RecordType = .visit,
        title: String = "Annual physical",
        date: Date = Date(timeIntervalSince1970: 1_700_000_000),
        provider: String = "Dr. Example",
        notes: String = "Fixture notes",
        createdAt: Date = Date(timeIntervalSince1970: 1_700_000_000),
        updatedAt: Date = Date(timeIntervalSince1970: 1_700_000_000)
    ) -> MedicalRecord {
        MedicalRecord(id: id, type: type, title: title, date: date, provider: provider,
                      notes: notes, createdAt: createdAt, updatedAt: updatedAt)
    }
}
```

Rules:
- Default values produce a valid, typical instance.
- Callers override only what matters for their test.
- Dates use fixed timestamps, never `Date()`; IDs are fixed UUIDs, never `UUID()`.
- Fixture data is invented. Never use real medical data in tests, screenshots, or logs.

## 8. Coordinator Testing

```swift
@MainActor
final class RecordsCoordinatorTests: XCTestCase {
    func test_showDetail_pushesDetailScreen() {
        let nav = UINavigationController()
        let sut = RecordsCoordinator(navigationController: nav, dependencies: .mock)
        sut.start()
        sut.showDetail(for: .fixture())
        XCTAssertEqual(nav.viewControllers.count, 2)
    }
}
```

Locking is a Coordinator behaviour: assert that `AppCoordinator.showLock()` leaves exactly one view
controller (the lock screen) and no child coordinators.

## 9. Anti-Patterns (Project-Specific)

- Repository tests using the on-disk SwiftData store or the real Keychain (use in-memory).
- Tests that depend on Face ID / passcode prompts (use the stub authenticator).
- A `-ui-testing` code path that is not wrapped in `#if DEBUG`.
- Asserting on decrypted content in logs or printing record fields from tests.
- Coordinator tests that render actual views — test the stack, not the UI.
- Using `Date()` or `UUID()` in fixture factories.
- UI tests that wait for or assert the software keyboard (`app.keyboards…exists`) before typing, or
  type with a bare `tap()` + `typeText(_:)` (use `typeTextRobustly(_:app:)`, §5.1).
- Long fixed retry loops around focus (for example 5 × 3 s); keep focus waits at about 1 s × 3
  attempts (§5.1).

## 10. Bug-Ticket Test Preservation

These are the detailed rules behind `completion-policy.md` §3 — a regression fix ships a test that
fails without the fix, and existing tests are never weakened to go green.

**Scope: any bug-fix work.** MedVault has no tracker, so bugs arrive in chat or as an explicit
Bugfix Spec request: a described misbehaviour, a pasted crash, "this screen shows the wrong date".
Determine applicability from the **actual nature of the work**, never from the absence of a ticket.

### 10.0 Bugfix Spec when a spec is requested

When the user asks for a spec for bug work, it runs as a **Bugfix Spec**, whose first document is
`bugfix.md` rather than `requirements.md` and which states three things explicitly:

| Section | Holds |
|---|---|
| **Current Behavior** | what happens today, with the conditions that trigger it |
| **Expected Behavior** | what should happen instead — the definition of fixed |
| **Unchanged Behavior** | what must still work exactly as before |

Tests follow those three sections directly: one set proving the bug exists before the fix, one
proving the fix resolves it, and one proving the unchanged set still holds.

- **A bug reported in chat with no spec** — write the three sets yourself in your working notes
  before fixing, and cover all three. See `completion-policy.md` §3 and §6.
- **A surface without Bugfix Spec support** — fall back to a standard spec and put the Current /
  Expected / **Unchanged** Behavior sections into `requirements.md` by hand. Say that you fell back.

Spec-type selection lives in `completion-policy.md` §6.

### 10.1 Preserve existing tests (if available)

First check whether relevant test cases already exist for the reported bug. When they do:

- Never modify, weaken, disable, skip, or delete an existing test case simply to make it pass.
- Do not change existing assertions, expected results, or test conditions to accommodate incorrect
  production behavior.
- Treat the existing tests as the **source of truth** for expected behavior while fixing the bug.

### 10.2 Fix production code

- Identify the root cause of the failing test case(s).
- Make the necessary corrections in the application/production source code.
- The existing failing tests must pass **without modifying their original expectations**.
- Avoid unrelated production code changes.

### 10.3 Adding new tests

- Add new test cases only when the production fix introduces or exposes behavior, code paths, or
  edge cases that the existing tests do not already cover.
- New tests **complement** existing tests; they never replace them.
- Do not create an alternative test to bypass or compensate for an existing failing test.

### 10.4 Verification

- Run the relevant existing tests **before and after** implementing the fix, whenever feasible.
  Scope the run to the affected tests (`-only-testing:`). Run both per §2.2 (labels
  `bugfix-before` and `bugfix-after`) so the two results are kept and can be compared.
- Verify the original failing tests pass **unaltered**.
- Verify the fix introduces no regressions — the **Unchanged Behavior** set is the checklist.
- If an existing test cannot pass without changing its expectations, or the test turns out to be
  genuinely outdated or contradictory to the requirements, **stop and report the conflict, then
  request clarification** before making any change to that test.

### 10.5 Feature work

This strict test-preservation policy applies to bug work. Feature work follows the normal workflow
(inline execution for chat requests, a Design-First Feature Spec when a spec is requested) and the
normal testing practices in this file.

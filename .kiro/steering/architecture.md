---
inclusion: always
---

# MedVault — Architecture

Owns the layering model, dependency direction, data flow, navigation, and dependency injection.
Stack choices and tooling live in `tech.md`; folder layout and file placement live in `structure.md`.

## How to use this file

**Shared rules** are sections 1–6 and 8–12. The UI stack section below is **Swift + SwiftUI**.

MedVault has **no API and no network access**. Every place this pattern normally mentions a Remote
DataSource, DTOs, or `APIClient` does not apply here; the Repository composes the Local DataSource
and the `RecordCipher` instead.

## 1. Pattern

**MVVM + Repository + Coordinator**, wired by manual constructor injection at the composition root.

```
View (SwiftUI)
  ↓ observes
ViewModel
  ↓ calls protocol only
Repository
  ↓ composes
Local DataSource (SwiftData)   +   RecordCipher (CryptoKit AES-GCM, key from KeyStore/Keychain)
```

There is no Remote DataSource in MedVault. If a network feature is ever added, it needs a new
decision (see `tech.md` §6 "No network" and `hipaa-compliance.md` H-TS-08).

**Navigation** is driven by Coordinators — each feature has a Coordinator that owns its navigation
flow and child screen creation.

**Layering rule:** nothing skips a layer, and dependencies point in one direction only —
View → ViewModel → Repository → DataSource. A DataSource never knows a Repository exists;
a Repository never knows a ViewModel exists.

## 2. Layer Responsibilities

| Layer | Owns | Must never |
|---|---|---|
| **View** | Declarative layout, user gestures, binding to ViewModel state | Talk to persistence, crypto, or a DataSource; hold business logic; build its own dependencies |
| **ViewModel** | UI state for exactly one screen, user intents, mapping domain models → view state, mapping errors → error state | Import SwiftData or CryptoKit types; construct its own dependencies; touch a model context |
| **Repository** | Single source of truth for one domain (records, audit); encrypt on write and decrypt on read via `RecordCipher`; map persistence entities ↔ domain models; emit audit events | Expose `@Model` types or ciphertext upward; know about SwiftUI |
| **Local DataSource** | Reads/writes encrypted payloads to SwiftData `ModelContext` | Decrypt or see plaintext fields; make network calls |
| **Security layer** (`Core/Security`) | Keychain key, AES-GCM cipher, device-owner authentication, app lock, privacy cover, pasteboard guard, data eraser | Hold UI state; be reached from Views directly |
| **Coordinator** | Navigation flow for a feature; screen creation; child coordinator lifecycle | Contain business logic; hold state beyond navigation |
| **Composition Root** | Wiring concrete types to protocols; creating top-level Coordinators | Be referenced from Views or ViewModels as a service locator |

## 3. Protocol Boundaries

Every cross-layer dependency is declared as a protocol and injected through the initializer.

```swift
protocol RecordsRepositoryProtocol {
    func records() async throws -> [MedicalRecord]
    func record(id: MedicalRecord.ID) async throws -> MedicalRecord
    func save(_ record: MedicalRecord) async throws
    func delete(id: MedicalRecord.ID) async throws
}

protocol AuditRepositoryProtocol {
    func log(_ action: AuditEvent.Action, recordID: MedicalRecord.ID?) async
    func events() async throws -> [AuditEvent]
}
```

- Naming: `<Domain>RepositoryProtocol` for the abstraction, `<Domain>Repository` for the implementation.
- No concrete type is ever referenced across a layer boundary — that is what makes ViewModels and
  Repositories unit-testable with `Mock*` doubles.
- Constructor injection only. No singletons, no global `shared` accessors, no service locator lookups
  from inside a ViewModel.

## 4. Model Types

Two distinct model kinds (no DTOs — there is no API), and they do not substitute for one another:

| Kind | Lives in | Crosses to |
|---|---|---|
| **Domain model** (plain `struct`, `Identifiable`, `Equatable`, `Sendable`) — `MedicalRecord`, `AuditEvent` | Shared, returned by Repositories | ViewModels and Views |
| **Persistence model** (SwiftData `@Model`) — `PersistedRecord`, `PersistedAuditEvent`: ID, timestamps, and one encrypted `Data` payload | Local DataSource | Never leaves the Repository |

The Repository owns persistence-entity → domain mapping, including decryption. Ciphertext or an
`@Model` reaching a View is an architectural defect, not a style nit.

## 5. Data Flow

Read path (record list):

1. View appears, `.task { await viewModel.load() }`.
2. ViewModel sets state to `.loading` and calls `recordsRepository.records()`.
3. Repository reads `PersistedRecord`s from the Local DataSource.
4. Repository decrypts each payload with `RecordCipher` (record ID as authenticated data). A failed
   authentication tag throws `AppError.integrity` and logs an `integrityFailure` audit event.
5. Repository returns domain models; the ViewModel maps them into `.success([MedicalRecord])`.
6. On failure the Repository throws a typed `AppError`; the ViewModel maps it to `.failure(message)`.

Write path (save record):

1. View sends the intent: `viewModel.save()`.
2. ViewModel calls `recordsRepository.save(_:)`.
3. Repository encrypts the fields into one AES-GCM payload, writes it via the Local DataSource,
   and logs a `create`/`update` audit event (record ID only).
4. ViewModel updates its state; the Coordinator dismisses the sheet.

## 6. State Modeling

Every data-driven screen models state explicitly rather than juggling loose booleans:

```swift
enum LoadState<Value> {
    case idle
    case loading
    case success(Value)
    case failure(String)
}
```

- `success` with an empty collection renders the empty state, not a blank screen.
- `isLoading` + `data` + `errorMessage` as three independent properties is disallowed — it permits
  impossible combinations.
- Search text and the type filter are ViewModel state applied to the loaded records; changing them
  never reloads or re-decrypts the store.
- Scroll position is a separate view-level signal from load state — resetting scroll never reloads data.

## UI stack — Swift + SwiftUI

Presentation is SwiftUI `View` observing a ViewModel. Coordinators wrap screens in
`UIHostingController` inside a `UINavigationController`. MedVault uses the UIKit app lifecycle
(`AppDelegate` `@main` + `SceneDelegate`) because the root window is a custom
`ActivityTrackingWindow` that feeds the auto-lock timer.

## 7. Navigation — Coordinator Pattern

Each feature owns a Coordinator that manages its navigation flow. Coordinators create screens,
inject dependencies, and manage child coordinators.

### 7.1 Coordinator Protocol

```swift
protocol Coordinator: AnyObject {
    var navigationController: UINavigationController { get }
    func start()
}

protocol ChildCoordinator: Coordinator {
    var parentCoordinator: Coordinator? { get set }
}
```

### 7.2 App Coordinator

The `AppCoordinator` switches between the Lock screen and the main flow. Locking removes every child
coordinator and replaces the navigation stack, so decrypted records leave memory.

```swift
final class AppCoordinator: Coordinator {
    let navigationController: UINavigationController
    private let dependencies: Dependencies
    private var childCoordinators: [Coordinator] = []

    init(navigationController: UINavigationController, dependencies: Dependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    func start() { showLock() }

    func showLock() {
        childCoordinators.removeAll()
        let viewModel = LockViewModel(authenticator: dependencies.authenticator)
        viewModel.onUnlocked = { [weak self] in self?.showRecords() }
        navigationController.setViewControllers(
            [UIHostingController(rootView: LockView(viewModel: viewModel))], animated: false)
    }

    private func showRecords() {
        let records = RecordsCoordinator(navigationController: navigationController,
                                         dependencies: dependencies)
        childCoordinators.append(records)
        records.start()
    }
}
```

### 7.3 Feature Coordinator

```swift
final class RecordsCoordinator: ChildCoordinator {
    let navigationController: UINavigationController
    weak var parentCoordinator: Coordinator?
    private let dependencies: Dependencies

    init(navigationController: UINavigationController, dependencies: Dependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    func start() {
        let viewModel = RecordListViewModel(repository: dependencies.recordsRepository)
        viewModel.coordinator = self
        navigationController.setViewControllers(
            [UIHostingController(rootView: RecordListView(viewModel: viewModel))], animated: false)
    }

    func showDetail(for record: MedicalRecord) {
        let viewModel = RecordDetailViewModel(record: record,
                                              repository: dependencies.recordsRepository)
        viewModel.coordinator = self
        navigationController.pushViewController(
            UIHostingController(rootView: RecordDetailView(viewModel: viewModel)), animated: true)
    }
}
```

### 7.4 Coordinator Rules

- Coordinators own the **what** of navigation (which screen next), not the **why** (business logic).
- ViewModels call coordinator methods to express navigation intent — they never push/pop directly.
- A Coordinator creates child Coordinators for sub-flows (`RecordsCoordinator`, `SettingsCoordinator`).
- Child Coordinators notify their parent via delegation when their flow completes.
- Modal presentation (Add/Edit sheet, Export sheet, share sheet) is managed by the owning Coordinator.
- Coordinators are testable: inject a mock/spy to verify navigation calls were made.

### 7.5 SwiftUI Integration

MedVault uses the UIKit-backed approach (§7.2–7.3) everywhere, because locking must tear down the
whole `UINavigationController` stack. Do not introduce a separate `NavigationStack` path coordinator.

## 8. Concurrency

- Swift 6 language mode with default actor isolation `MainActor`.
- All Repository and DataSource methods are `async throws`. No completion handlers, no Combine
  publishers in new code.
- ViewModels are `@MainActor` so state mutations are always main-thread.
- Isolate shared mutable state in an `actor` or keep it on the main actor; no `nonisolated(unsafe)`.
- SwiftData access goes through the Local DataSource's `ModelContext`; UI-facing reads use the
  `@MainActor` context.

## 9. Error Handling

One app-wide typed error surface. Repositories translate crypto, Keychain, and persistence failures
into it before they reach a ViewModel.

```swift
enum AppError: Error, Equatable {
    case notFound
    case persistence
    case encryption
    case integrity          // AES-GCM tag check failed: record was altered
    case keyUnavailable     // Keychain key missing or inaccessible
    case passcodeNotSet     // device has no passcode; storing records is refused
    case authenticationFailed
    case authenticationCancelled
    case export
    case unknown
}
```

- `AppError` is `Equatable` so tests can assert on it in one line.
- ViewModels only ever handle `AppError` — never `CryptoKitError`, `OSStatus`, `LAError`, or a SwiftData error.
- Errors are never silently swallowed. Every failure resolves to a rendered error state with a
  clear, localized, user-friendly message — never raw error text, record contents, or debug output.
  Whether a recovery affordance (Retry / Cancel) is shown is decided per failure.

## 10. Dependency Container

A simple struct groups all dependencies for injection at the composition root:

```swift
struct Dependencies {
    let modelContainer: ModelContainer
    let keyStore: KeyStoreProtocol
    let cipher: RecordCipherProtocol
    let authenticator: DeviceAuthenticating
    let lockController: AppLockController
    let recordsRepository: RecordsRepositoryProtocol
    let auditRepository: AuditRepositoryProtocol
    let pdfRenderer: RecordPDFRendering
    let dataEraser: DataErasing
}
```

- Created once at launch in `SceneDelegate`.
- Passed to the `AppCoordinator`, which passes relevant subsets to child Coordinators.
- Never accessed as a global. If a ViewModel needs a dependency, it receives it via `init`.
- With the `-ui-testing` launch argument (DEBUG builds only) the container is built with an in-memory
  store, an in-memory key store, and a stub authenticator.

## 11. Security layer

`Core/Security` holds all PHI protection, behind protocols so it can be mocked (`hipaa-compliance.md`
H-AS-06):

| Type | Responsibility |
|---|---|
| `KeyStore` | Creates/reads the 256-bit key in the Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`) |
| `RecordCipher` | AES-GCM seal/open of one record payload; record ID bound as authenticated data |
| `DeviceAuthenticator` | `LAContext` device-owner authentication; passcode-set check |
| `AppLockController` | 5-minute inactivity timer and lock on background; tells `AppCoordinator` to lock |
| `ActivityTrackingWindow` | Root `UIWindow` subclass that reports touches to `AppLockController` |
| `PrivacyShield` | App-switcher cover; hides content while the screen is captured |
| `PasteboardGuard` | Rewrites in-app copies as `localOnly` with a 2-minute expiry |
| `DataEraser` | Erase all data: store, audit log, Keychain key |

Rules: no PHI in logs, `UserDefaults`, caches, or notifications; only the Repository sees plaintext
fields; export goes through re-authentication and an audit event.

## 12. Testability Consequences

The rules above exist so that:

- ViewModels are tested against `MockRecordsRepository` with no store or Keychain.
- Repositories are tested with an in-memory `ModelContainer`, an in-memory key store, and the real cipher.
- Coordinators are tested by asserting navigation stack changes via a spy/mock.
- The `Dependencies` container can be replaced with a test variant providing all mocks.

If a layer cannot be tested in isolation, the dependency direction or the protocol boundary is wrong —
fix the design rather than the test.

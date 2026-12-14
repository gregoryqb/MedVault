---
inclusion: always
---

# MedVault — Project Structure

Owns the folder layout, file placement rules, and naming conventions for the Xcode project.
Architecture decisions live in `architecture.md`; stack choices in `tech.md`.

## How to use this file

**Shared rules** (placement, naming, file rules, Xcode) apply to the whole project. The UI stack is
**Swift + SwiftUI**.

## UI stack — Swift + SwiftUI

## 1. Folder Layout

Deviations from the catalog template, on purpose:
- No `Core/Networking/`, `DataSources/Remote/`, or DTOs — MedVault has no API.
- `App/` has `AppDelegate.swift` + `SceneDelegate.swift` instead of `MedVaultApp.swift` (UIKit
  lifecycle; the root window is a custom `ActivityTrackingWindow` used for auto-lock).
- No `Supporting Files/Info.plist` — Info.plist is generated from build settings.
- `MedVault.entitlements` lives at the repo root.
- No `Config/*.xcconfig` yet; add one only when a build setting needs it.

```
MedVault/
├── App/
│   ├── AppDelegate.swift               # @main, UIKit lifecycle
│   ├── SceneDelegate.swift             # Creates ActivityTrackingWindow, Dependencies, AppCoordinator
│   ├── AppCoordinator.swift            # Root coordinator: Lock ↔ main flow
│   └── Dependencies.swift              # Composition root / DI container
├── Core/
│   ├── Persistence/
│   │   ├── PersistenceManager.swift    # ModelContainer setup, file protection, backup exclusion
│   │   └── Models/
│   │       ├── PersistedRecord.swift   # @Model: id, timestamps, encrypted payload
│   │       └── PersistedAuditEvent.swift
│   ├── Security/
│   │   ├── KeyStore.swift              # Keychain AES key
│   │   ├── RecordCipher.swift          # AES-GCM seal/open, record ID as AAD
│   │   ├── DeviceAuthenticator.swift   # LocalAuthentication
│   │   ├── AppLockController.swift     # 5-min inactivity + background lock
│   │   ├── ActivityTrackingWindow.swift
│   │   ├── PrivacyShield.swift         # App-switcher cover, screen-capture hiding
│   │   ├── PasteboardGuard.swift       # localOnly + 2-min expiry
│   │   └── DataEraser.swift            # Erase all data
│   ├── Export/
│   │   └── RecordPDFRenderer.swift
│   ├── DesignSystem/
│   │   ├── Colors.swift                # AppColor enum
│   │   ├── Typography.swift            # AppFont enum
│   │   ├── Spacing.swift               # AppSpacing enum
│   │   └── Components/                 # RecordRow, RecordTypeBadge, LockScreen content, etc.
│   └── Extensions/                     # Shared Swift/Foundation extensions (add when needed)
├── Models/
│   └── Domain/
│       ├── MedicalRecord.swift
│       ├── RecordType.swift
│       ├── AuditEvent.swift
│       ├── AppError.swift
│       └── LoadState.swift
├── DataSources/
│   └── Local/
│       └── Services/
│           ├── RecordLocalDataSource.swift
│           └── AuditLocalDataSource.swift
├── Repositories/
│   ├── RecordsRepository.swift
│   └── AuditRepository.swift
├── Features/
│   ├── Lock/
│   │   ├── Views/                      # LockView
│   │   └── ViewModels/                 # LockViewModel
│   ├── Records/
│   │   ├── Coordinator/
│   │   │   └── RecordsCoordinator.swift
│   │   ├── Views/
│   │   │   ├── RecordListView.swift
│   │   │   ├── RecordDetailView.swift
│   │   │   └── RecordEditorView.swift
│   │   └── ViewModels/                 # RecordListViewModel, RecordDetailViewModel, RecordEditorViewModel
│   ├── Export/
│   │   ├── Views/
│   │   │   └── ExportView.swift
│   │   └── ViewModels/
│   │       └── ExportViewModel.swift
│   └── Settings/
│       ├── Coordinator/
│       │   └── SettingsCoordinator.swift
│       ├── Views/
│       │   ├── SettingsView.swift
│       │   ├── PrivacyNoticeView.swift
│       │   └── AuditLogView.swift
│       └── ViewModels/
└── Resources/
    └── Assets.xcassets

MedVault.entitlements                    # repo root

MedVaultTests/
├── Helpers/
│   ├── Mocks/                          # MockRecordsRepository, MockAuditRepository, MockAuthenticator, InMemoryKeyStore…
│   └── Extensions/                     # MedicalRecord+Fixture.swift, XCTestCase+Helpers.swift
├── ViewModels/
├── Repositories/
├── Security/                           # RecordCipher, KeyStore, AppLockController, PasteboardGuard, DataEraser tests
└── Coordinators/

MedVaultUITests/
├── Helpers/
│   ├── XCUIApplication+Launch.swift    # -ui-testing launch argument
│   └── UITestSupport.swift             # Shared text-entry / keyboard helpers (testing.md §5.1)
├── Flows/                              # Unlock, add/edit/delete record, search/filter, export, erase
└── Pages/                              # Page objects (testing.md §4.2); create with the first flow that needs one

docs/hipaa/risk-analysis.md             # H-AS-01 threat model
```

## 2. Placement Rules

| What | Where | Why |
|------|-------|-----|
| Domain models | `Models/Domain/` | Shared across features, no feature owns them |
| SwiftData models | `Core/Persistence/Models/` | Persistence concern, isolated from features |
| Crypto, Keychain, auth, lock, privacy | `Core/Security/` | One PHI-protection layer (H-AS-06) |
| PDF rendering | `Core/Export/` | Shared export service, no UI |
| Local DataSources | `DataSources/Local/Services/` | SwiftData read/write of encrypted payloads |
| Repositories | `Repositories/` | Shared across features, one per domain |
| Feature screens | `Features/<Name>/Views/` | Co-located with their ViewModel |
| Feature ViewModels | `Features/<Name>/ViewModels/` | One ViewModel per screen |
| Feature Coordinators | `Features/<Name>/Coordinator/` | Owns navigation for the feature |
| Reusable components | `Core/DesignSystem/Components/` | Shared UI building blocks |
| Test mocks | `MedVaultTests/Helpers/Mocks/` | One mock per protocol |
| Fixture factories | `MedVaultTests/Helpers/Extensions/` | `.fixture()` per domain model |

## 3. Naming Conventions

| Type | Pattern | Example |
|------|---------|---------|
| View | `<Feature>View` | `RecordListView`, `LockView` |
| ViewModel | `<Feature>ViewModel` | `RecordListViewModel`, `ExportViewModel` |
| Repository protocol | `<Domain>RepositoryProtocol` | `RecordsRepositoryProtocol` |
| Repository impl | `<Domain>Repository` | `RecordsRepository` |
| Coordinator | `<Feature>Coordinator` | `RecordsCoordinator`, `SettingsCoordinator` |
| Domain model | Plain name | `MedicalRecord`, `AuditEvent` |
| SwiftData model | `Persisted<Entity>` | `PersistedRecord`, `PersistedAuditEvent` |
| Local DataSource | `<Entity>LocalDataSource` | `RecordLocalDataSource` |
| Mock | `Mock<Protocol>` | `MockRecordsRepository` |
| Test class | `<Subject>Tests` | `RecordListViewModelTests`, `RecordCipherTests` |

## 4. File Rules

- **One primary type per file.** File name matches the type (`RecordListViewModel.swift`).
- **Small, focused extensions** go in `Core/Extensions/` with the filename pattern
  `<ExtendedType>+<Capability>.swift` (e.g., `Date+RecordFormatting.swift`).
- **No God files.** If a file exceeds ~300 lines, it likely needs splitting.
- **Tests mirror source structure.** `Repositories/RecordsRepository.swift` →
  `MedVaultTests/Repositories/RecordsRepositoryTests.swift`.

## 5. Xcode Project Organization

- Group structure matches the filesystem 1:1. No virtual groups that diverge from disk layout.
- Xcode scheme: `MedVault` (for build + test of all targets).
- Test targets: `MedVaultTests` (unit), `MedVaultUITests` (UI flows).
- No package dependencies (no SPM, no CocoaPods, no Carthage). Adding one needs a vendor review
  (`hipaa-compliance.md` H-AS-04).

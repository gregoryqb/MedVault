---
inclusion: always
---

# MedVault — Product

## 1. Purpose

MedVault lets one person save, view, search, and export **their own** medical records on their
iPhone. Records never leave the device unless the user exports a PDF and chooses where to send it.
There is no backend, no account, and no network access.

## 2. Platform

| Item | Value |
|---|---|
| Platform | iPhone, iOS 26.0+ |
| Orientation | Portrait and landscape (SwiftUI layout adapts) |
| Users | A single device owner; no accounts, no sharing between users |
| Connectivity | None required, none used — fully offline |

## 3. Core Principles

1. **Private by default.** Records are encrypted at rest, locked behind device-owner authentication,
   and hidden from the app switcher, screen capture, and other apps' pasteboard.
2. **Offline only.** No network calls, no third-party SDKs, no analytics, no crash reporting services.
3. **The user owns the data.** They can export it (PDF) and erase all of it at any time.
4. **Accessible.** Dynamic Type, VoiceOver, sufficient contrast, Light and Dark Mode.
5. **Testable.** Every layer is behind a protocol and covered by XCTest / XCUITest.

## 4. Feature Areas

| Feature | Screens | Data-layer types | Phase |
|---|---|---|---|
| Lock | Lock screen (Face ID / Touch ID / passcode); "passcode required" state | `DeviceAuthenticator`, `AppLockController` | 1 |
| Records | Record list with search and type filter; Record detail | `RecordsRepository`, `RecordLocalDataSource`, `RecordCipher` | 1 |
| Add / Edit | Add/Edit record sheet | `RecordsRepository` | 1 |
| Export | Export PDF sheet (re-authenticate → render → share sheet) | `RecordPDFRenderer`, `AuditRepository` | 1 |
| Settings | Settings (auto-lock info, privacy notice, activity log, erase all data) | `AuditRepository`, `DataEraser` | 1 |

### 4.1 Domain model

`MedicalRecord`: `id` (UUID), `type` (`RecordType`: visit, labResult, medication, allergy,
immunization, other), `title`, `date`, `provider`, `notes`, `createdAt`, `updatedAt`.

`AuditEvent`: action (view, create, update, delete, export, erase, unlock, integrityFailure),
record ID (optional), timestamp. Never record contents.

### 4.2 Key behaviours

- The app refuses to store records if the device has no passcode set.
- Auto-lock after **5 minutes** of inactivity and immediately when the app enters the background.
  Locking clears the navigation stack so decrypted records leave memory.
- App-switcher privacy cover; content hidden while the screen is captured or recorded.
- Copies made inside the app are local-only and expire after 2 minutes.
- PDF export requires re-authentication, writes a protected temporary file, and deletes it after the
  share sheet closes. Each export is logged.
- "Erase all data" deletes the store, the activity log, and the encryption key.

## 5. Non-Functional Requirements

| Area | Requirement |
|---|---|
| Security | AES-GCM encryption per record, 256-bit key in Keychain (this device only), complete file protection, excluded from backup; see `hipaa-compliance.md` |
| Privacy | No PHI in logs, `UserDefaults`, notifications, URLs, or caches |
| Performance | Record list of 1,000 records loads and filters without visible lag |
| Accessibility | All controls labelled for VoiceOver; Dynamic Type up to accessibility sizes |
| Reliability | Tampered records are detected and reported, never shown as valid |

## 6. Out of Scope

- Accounts, sign-in, sync, iCloud, or any backend
- Sharing with providers, health plans, or other apps (other than the user's own PDF export)
- HealthKit, FHIR import, or any data import from other sources
- Attachments, photos, or document scanning
- iPad, Mac, and watchOS apps
- Push notifications

## 7. Project Management

No tracker. Work items use the placeholder key **MV** (`MV-1`, `MV-2`, …) for branch names and
commit references, e.g. `feature/MV-1-record-list`. No `backlog.md`.

## 8. Compliance

HIPAA: enabled (see `hipaa-compliance.md`). This is engineering guidance, not legal advice.

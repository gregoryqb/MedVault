# MedVault — Risk Analysis (H-AS-01)

Date: 2026-12-08. Rules version: eCFR 2026-12-08.
Basis: 45 CFR §164.308(a)(1)(ii)(A) risk analysis ("an accurate and thorough assessment of the
potential risks and vulnerabilities to the confidentiality, integrity, and availability" of ePHI) and
§164.308(a)(1)(ii)(B) risk management (security measures that reduce those risks "to a reasonable and
appropriate level"). Row IDs refer to the Decision log in `.kiro/steering/hipaa-compliance.md` §7.

Engineering guidance, not legal advice.

## 1. Scope

MedVault is an offline, single-user iPhone app. There is no backend, no account, no network access,
and no third-party SDK. PHI leaves the device only when the user exports a PDF and picks a share
target.

## 2. Assets

| Asset | Where | Sensitivity |
|-------|-------|-------------|
| Medical records (type, title, date, provider, notes) | Encrypted SwiftData payload | High (PHI) |
| Encryption key (AES-256) | Keychain, `WhenUnlockedThisDeviceOnly` | High (unlocks all PHI) |
| Audit log (actions, record IDs, timestamps) | Encrypted SwiftData | Medium (no contents) |
| Exported PDF | Protected temp file, then the user's share target | High (PHI) |
| Decrypted records in memory | App process while unlocked | High (PHI) |

## 3. Threats and Controls

| # | Threat | Control | Residual risk | HIPAA row |
|---|--------|---------|---------------|-----------|
| T1 | Lost or stolen device | App refuses to store records without a device passcode; device-owner authentication to unlock; AES-GCM encryption at rest; complete file protection; key is this-device-only | Low | H-PS-01, H-TS-07, H-TS-03, H-BN-01 |
| T2 | Device backup extraction (iTunes/Finder or iCloud) | Store excluded from backup; Keychain key `ThisDeviceOnly` so it never migrates; payloads are ciphertext | Low | H-TS-03, H-PHI-02 |
| T3 | App-switcher snapshot or shoulder surfing | `PrivacyCoverView` shown before the snapshot; lock on background; 5-minute inactivity lock | Low | H-PS-02, H-TS-02 |
| T4 | Screen recording or mirroring | Content hidden while the screen is captured | Low | H-PS-02 |
| T5 | Clipboard leakage to other apps or devices | In-app copies rewritten `localOnly` with a 2-minute expiry | Low | H-PS-03 |
| T6 | Store file tampering (altered or swapped payloads) | AES-GCM tag with record ID as authenticated data; failures raise `AppError.integrity`, are never shown, and are logged as audit events | Low | H-TS-06, H-AS-02 |
| T7 | PDF shared to an unsafe target | Re-authentication before export; warning footnote that the PDF leaves MedVault's protection; temp file uses complete protection and is deleted after the share sheet closes; export audited | Medium (after sharing, the target controls the file) | H-PHI-02, H-TS-05, H-PR-08 |
| T8 | Jailbroken device | Keychain and file protection still apply while locked; no App Attest (no server). A jailbroken, unlocked device can read app memory | High (accepted; outside app control) | H-AS-05 |
| T9 | Forgotten unlocked phone | 5-minute inactivity auto-lock and immediate lock on background; lock clears the navigation stack so decrypted records leave memory | Medium (exposure window up to 5 minutes) | H-TS-02 |

## 4. Accepted Risks

- **T7:** the user chooses the share target; MedVault cannot protect the PDF afterwards.
- **T8:** detecting or blocking jailbreaks is unreliable; the risk is accepted for a personal app.
- **T9:** the 5-minute timeout trades usability for exposure; §164.312(a)(2)(iii) leaves the
  "predetermined time of inactivity" to the organisation.

## 5. Review Cadence

Update this document with every feature that adds a record field, a new place PHI is stored or
sent, a dependency, or a network capability. Each update re-runs the live rule fetch
(`hipaa-compliance.md` §0.3) and records the new date at the top.

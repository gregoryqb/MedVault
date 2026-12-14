---
inclusion: always
---
# HIPAA Compliance (medical / health apps)

**This file stores no regulatory text.** Every HIPAA requirement (what the rule says, whether it is required or addressable, deadlines, thresholds, definitions) is **fetched live from the official URLs in §0 each time HIPAA work happens**, so the latest version of the rules is always used. This file only holds: when to ask, which official section to fetch for each topic, how to turn the fetched text into iOS code, how to audit, and the project's decision log.

This file is a **power template** (`inclusion: manual`). When a project adopts HIPAA, the wizard copies it to the workspace as `.kiro/steering/hipaa-compliance.md` with `inclusion: always` and fills in the **Decision log** (§7).

> Kiro is not a lawyer. Tell the user once per project that this is engineering guidance, not legal advice, and does not replace a HIPAA compliance professional. Never claim an app is "HIPAA certified" or "HIPAA compliant"; say which controls are implemented and verified, and against which fetched version of the rules.

---

## 0. Official sources — fetch live, every time

### 0.1 Sources in priority order

| Priority | Source | Human URL | Use it for |
|----------|--------|-----------|-----------|
| **1** | **eCFR — 45 CFR Parts 160, 162, 164** | https://www.ecfr.gov/current/title-45/subtitle-A/subchapter-C | The legally binding rule text **in force today** (updated daily). |
| **2** | **Federal Register — documents changing 45 CFR 160/162/164** | https://www.federalregister.gov/documents/search?conditions%5Bcfr%5D%5Btitle%5D=45&conditions%5Bcfr%5D%5Bpart%5D=164 | New **final rules** not yet in eCFR, **proposed rules**, effective dates and compliance dates. |
| **3** | **HHS Office for Civil Rights — HIPAA for Professionals** | https://www.hhs.gov/hipaa/for-professionals/index.html | Official interpretation and guidance: [Security Rule](https://www.hhs.gov/hipaa/for-professionals/security/index.html), [Privacy Rule](https://www.hhs.gov/hipaa/for-professionals/privacy/index.html), [Breach Notification](https://www.hhs.gov/hipaa/for-professionals/breach-notification/index.html). |

Personal health record vendors (not HIPAA): **FTC Health Breach Notification Rule, 16 CFR Part 318** — https://www.ecfr.gov/current/title-16/chapter-I/subchapter-C/part-318

**Never use as a source of rules:** HIPAA Journal, law-firm alerts, vendor blogs, or anything remembered from training. They may be read to find *where* to look, never cited as *what the rule says*.

**Conflict rule:** eCFR (1) = in force today. Federal Register final rule (2) with a future effective/compliance date = coming; implement it if the compliance date falls before the app's planned release or within 12 months, and say so. HHS guidance (3) interprets 1–2 and cannot override them. A **proposed** rule is never treated as in force.

### 0.2 Endpoints to call (machine-readable; tested and working)

Replace `{DATE}` with title 45's `up_to_date_as_of` value from step L1. The eCFR `full` endpoint requires a compressed response: from a shell use `curl -s --compressed "<url>"` (without `--compressed` it returns HTTP 406). Strip XML tags to read the text, e.g. `| sed -E 's/<[^>]+>//g'`.

| Step | Purpose | URL |
|------|---------|-----|
| L1 | eCFR currency date for Title 45 (and 16) | `https://www.ecfr.gov/api/versioner/v1/titles.json` → read `up_to_date_as_of` for `"number":45` |
| L2 | **Current text of one section** (use for every §5 row you implement or audit) | `https://www.ecfr.gov/api/versioner/v1/full/{DATE}/title-45.xml?part=164&section=164.312` (change `part` / `section`) |
| L2b | FTC rule text (PHR vendors only) | `https://www.ecfr.gov/api/versioner/v1/full/{DATE}/title-16.xml?part=318&section=318.3` |
| L3 | Amendment history per section (shows if a section changed recently) | `https://www.ecfr.gov/api/versioner/v1/versions/title-45.json?part=164` |
| L4 | **Newest Federal Register documents** changing HIPAA (run for `part=160`, `162`, `164`) | `https://www.federalregister.gov/api/v1/documents.json?conditions[cfr][title]=45&conditions[cfr][part]=164&order=newest&per_page=10&fields[]=title&fields[]=type&fields[]=publication_date&fields[]=effective_on&fields[]=dates&fields[]=abstract&fields[]=raw_text_url&fields[]=html_url` |
| L4b | Full text of a Federal Register rule found in L4 | the document's `raw_text_url` |
| L5 | Documents on public inspection (published in the next few days) | `https://www.federalregister.gov/api/v1/public-inspection-documents/current.json` → keep items whose title or agency mentions HIPAA / HHS Office for Civil Rights |
| L6 | HHS OCR guidance | the §0.1 HHS URLs. These pages often return HTTP 403 to automated fetches; if so, run a web search restricted to `site:hhs.gov` with the topic, and fetch the result. If still blocked, say so and rely on L2/L4 |

### 0.3 Live fetch procedure (mandatory, no caching between tasks)

Run it **every time**:
- H0 is answered **Yes**;
- an existing-project HIPAA audit (§6) starts;
- before implementing, changing, or reviewing **any** HIPAA control (each spec, each chat task that touches PHI);
- the user says "check HIPAA updates" or "latest HIPAA rules".

Within one task, a fetch may be reused; a new task fetches again.

1. **L1** — get today's eCFR date. Record it.
2. **L4 + L5** — list Federal Register documents for Parts 160/162/164 newer than the last `REG-CHECK` in the Decision log (first run: list the 10 newest). For each **Rule** (final): read `dates` and `abstract`, then fetch `raw_text_url` (L4b) and find the amended sections and the effective and compliance dates. For each **Proposed Rule**: record title + URL only.
3. **L2** — for every §5 row in scope, fetch the cited section(s). From the fetched text, extract: the standard, each implementation specification, whether it is *Required* or *Addressable*, and any deadline, threshold, or fee rule. Use **only** this extracted text to decide what to build. If a final rule from step 2 amends that section and its compliance date applies (§0.1 conflict rule), use the amended text from L4b instead and note it.
4. **L6** — when the fetched text leaves a design question open (e.g. what counts as "reasonable" identity verification), look for HHS guidance on that topic.
5. **Tell the user** in one short message: eCFR date used, any new or upcoming final rules (title, URL, effective date, compliance date), and what that changes in the app. No question is asked (R3).
6. **Record** a `REG-CHECK` row in the Decision log: date, eCFR `up_to_date_as_of`, sections fetched, Federal Register documents found.
7. **If a source cannot be reached:** say exactly which one failed, do not invent or recall rule text, implement only from sections that were fetched, and mark affected rows `Blocked — source unreachable` until a later fetch succeeds.

**Quote rule:** when citing fetched regulatory text to the user, cite the section number and keep quotes short; summarise in plain words.

---

## 1. Interaction rules (mandatory)

| # | Rule |
|---|------|
| R1 | **One question only.** If a new or existing project is related to health or medicine (§2), ask the H0 question before architecting. This is the **only** HIPAA question. Only a **Yes** turns HIPAA on. |
| R2 | **Requirements first, regulations second.** After a Yes, read the project requirements (description, PRD, features, data model, APIs, third-party SDKs) and select every §5 row whose **Relevant when** condition matches. Rows that don't match are logged `Not applicable — <reason>`. |
| R3 | **Yes means implement everything relevant, without further questions.** No per-regulation yes/no, no shortlist approval, no applicability question. Ask only for missing facts that block implementation (§4.3). |
| R4 | **Record every regulation** in the Decision log (§7) with its status and the eCFR date of the text it was built against. |
| R5 | **Existing projects get an audit before any change** (§6). Report the verdict, then ask once: "Shall we use HIPAA regulations in this project?" On Yes, fix every gap without asking per regulation. |
| R6 | **Organisational items are not code** (§5.7). List them for the user; draft templates only if asked. |
| R7 | **Unsure whether data is PHI?** Ask; if the user doesn't know, treat it as PHI. |
| R8 | **Live rules only.** Never state a HIPAA requirement, deadline, threshold, or required/addressable status from memory or from this file. Fetch it (§0.3) and cite the section. |

---

## 2. When the HIPAA question fires (triggers)

Ask H0 when **any** of these appear in the project description, PRD, tickets, feature list, or (existing repos) the code:

- Patients, clinicians, doctors, nurses, clinics, hospitals, pharmacies, prescriptions, e-prescribing, medications
- Medical records, EHR/EMR, charts, visit notes, vitals, allergies, lab results, diagnoses, treatment or care plans, imaging
- Telehealth / telemedicine, appointment booking with a provider, symptom checkers that send data to a provider
- Health insurance, health plans, claims, medical billing, clearinghouse functions
- Mental health / therapy, substance-use treatment
- Health or fitness data shared with a provider, health plan, or personal health record (HealthKit data leaving the device counts)
- Code signals: `HealthKit`, FHIR/HL7 models, `Patient`, `Encounter`, `Prescription`, `MedicalRecord`, `Diagnosis`, `InsuranceClaim`, EHR vendor API calls

If unsure whether the app is health related, ask anyway. For a general wellness app with no provider, health plan, or PHR involvement, ask and mention that HIPAA may not apply and that the FTC rule (16 CFR Part 318) may apply instead.

---

## 3. Where to fetch each concept

Fetch these with L2 (`part` = the number before the dot). Do not rely on remembered definitions.

| Concept | Fetch |
|---------|-------|
| Covered entity, business associate, PHI, health plan, health care provider, workforce | 45 CFR §160.103 |
| Who the Security Rule applies to | §164.302 |
| Security Rule definitions (ePHI, access, encryption, security incident, …) | §164.304 |
| General rules, flexibility of approach, required vs addressable | §164.306 |
| Administrative safeguards | §164.308 |
| Physical safeguards | §164.310 |
| Technical safeguards | §164.312 |
| Organizational requirements (BA contracts) | §164.314 |
| Policies, procedures, documentation, retention | §164.316 |
| Breach definitions, "unsecured PHI" | §164.402 |
| Breach notice to individuals / media / HHS / by a BA | §164.404, §164.406, §164.408, §164.410 |
| Privacy Rule definitions | §164.501 |
| Uses and disclosures, minimum necessary | §164.502, §164.514(d) |
| De-identification | §164.514(a)–(b) |
| Authorizations | §164.508 |
| Agree / object opportunities | §164.510 |
| Notice of Privacy Practices | §164.520 |
| Restrictions, confidential communications | §164.522 |
| Right of access (incl. directing copies to a third party) | §164.524 |
| Right to amend | §164.526 |
| Accounting of disclosures | §164.528 |
| Privacy administrative requirements (privacy official, training, sanctions, documentation) | §164.530 |
| Transition provisions (e.g. BA contract transition) | §164.532 |
| PHR vendor breach rule (FTC) | 16 CFR §318.2–318.6 |

Section numbers can change when a final rule is published. If L2 returns an empty or "reserved" section, or L4 shows an amendment, follow the amended structure.

---

## 4. Workflows

### 4.1 H0 — the HIPAA question

This is the **only** HIPAA question. Ask it as soon as §2 triggers are detected, before architecture (new project), or right after the §6 audit report (existing project):

---

This looks like a **health / medical** application (<evidence from the request>).

**Do we need to implement HIPAA regulations in this project?** (yes / no)

- **Yes** — I'll fetch the latest official rules (eCFR, Federal Register, HHS OCR), then implement every HIPAA regulation that applies to this app, end to end, without asking about each one.
- **No** — I'll continue without HIPAA controls. You can turn this on later by saying "enable HIPAA".

This is engineering guidance, not legal advice.

---

**Applicability is inferred, not asked.** Fetch §160.103 and decide from the requirements; record it as `Applicability`:
- Provider, pharmacy, health plan, or clearinghouse runs the app → covered entity
- App is built or hosted for one of those → business associate
- Consumer health data with no provider or health plan → PHR vendor (also fetch 16 CFR Part 318; still implement the technical controls)
- Unclear → business associate, and also implement the patient-rights rows (H-PR-03 to H-PR-06) if the app is patient-facing

### 4.2 Greenfield path (H0 = Yes)

Run every step without stopping for approval:

0. **Live fetch** (§0.3).
1. **Learn the requirements:** features, screens, every data field that could be PHI, where PHI is stored, who sees it (roles), third-party SDKs and services, offline needs.
2. **Map PHI data flows** (H-PHI-01) into the PHI inventory (§7).
3. **Select rows** in §5 whose **Relevant when** matches; log the rest `Not applicable — <reason>`.
4. **Architect** all selected rows: PHI data/security module, session and auth layer, audit service, encrypted store, pinned network layer, screen privacy, patient-rights flows that apply.
5. **Implement** each row from **the fetched rule text** (step 0) using the §5 iOS column as the technique. Where the fetched text sets a number (deadline, timeout, retention period, threshold), use that number and cite the section in a code comment. Commit body names the row ID and section (e.g. `Implements H-TS-02 (45 CFR 164.312(a)(2)(iii), eCFR 2026-11-17)`).
6. **Verify** (§4.4) and log `Implemented — verified` or `Implemented — not verified (<reason>)`.
7. **Report** once: every row ID with status and section, the eCFR date used, upcoming final rules, PHI and vendor inventories, blocking facts, and the §5.7 organisational list.

### 4.3 What still needs the user

- **Never ask** whether to include, skip, or approve a regulation after H0 = Yes.
- **Ask only for missing facts** that block implementation: audit-log endpoint, identity provider, pinned certificate hashes, roles, or a timeout the rules leave to the organisation (propose a value, say so). Batch them in one message and keep building everything else.
- **Requirements change** (new PHI field, SDK, role) → re-run §0.3 and selection, implement newly relevant rows, report what was added.

### 4.4 Verification

A control is not done until checked by execution:
- Unit tests for policy logic (timeout, role checks, redaction, audit entries).
- XCUITest for user-facing flows (consent, session timeout, export).
- Runtime checks: app-switcher snapshot covered, PHI files use `NSFileProtectionComplete`, calls fail on a non-pinned certificate, logs contain no PHI.
- If a check cannot run, say so.

### 4.5 Existing-project path

1. Detect triggers (§2) during discovery.
2. Run §0.3, then the §6 audit read-only, judging each row against the **fetched** text.
3. Give one verdict: **Uses HIPAA correctly** / **Uses HIPAA partially or incorrectly** (name the gaps) / **Does not use HIPAA**.
4. Ask: **"Shall we use HIPAA regulations in this project?"** (yes / no).
5. **Yes** → §4.2 steps 1–7. Correct controls are logged `Already implemented — verified`; every missing, partial, or incorrect control is fixed without asking. During onboarding, fixes start after setup has written `.kiro/`.
6. **No** → log `HIPAA: declined`, mention the highest-risk gaps once, change nothing.

---

## 5. Regulation catalog (topic → section to fetch → iOS technique)

The **Fetch** column says which official text defines the requirement. The **iOS technique** column is engineering guidance for meeting it on iOS; it is not the rule. If the fetched text requires more or less than the technique, follow the fetched text. Rows marked **BP** are security best practice that supports the cited section; they are built whenever relevant because they are the usual way to meet it on iOS.

### 5.1 Foundations

| ID | Topic | Fetch | Relevant when | iOS technique | Audit check |
|----|-------|-------|---------------|---------------|-------------|
| H-APP-01 | Applicability | §160.103; 16 CFR §318.2 | Always | Record CE / BA / PHR in Decision log | `Applicability` row exists |
| H-PHI-01 | Identify PHI and map data flows | §160.103 (PHI), §164.308(a)(1)(ii)(A) | Always | PHI inventory (§7); mark PHI model properties (e.g. `PHIField` wrapper or doc tag) | Every health-data model listed |
| H-PHI-02 | Keep PHI out of extra stores | §164.308(a)(1)(ii)(B), §164.312(a)(2)(iv) | PHI stored on device | One encrypted PHI store; no PHI in `UserDefaults`, `URLCache`, temp files, image caches | grep PHI fields in those APIs |

### 5.2 Privacy Rule

| ID | Topic | Fetch | Relevant when | iOS technique | Audit check |
|----|-------|-------|---------------|---------------|-------------|
| H-PR-01 | Minimum necessary | §164.502(b), §164.514(d) | App fetches or shows PHI | Per-screen DTOs / API field selection; role-based field masking; no "fetch everything" | One giant patient DTO; `*` queries |
| H-PR-02 | Authorizations; agree/object | §164.508, §164.510 | PHI used for marketing, research, third-party sharing, or other uses the fetched text says need authorization | Versioned authorization screen (text version, timestamp, user ID, revoke), stored server-side, checked before the use | Screen exists, versioned, revocable, enforced |
| H-PR-03 | Notice of Privacy Practices | §164.520 | CE (or BA contract requires it) and patient-facing | Server-driven NPP screen from onboarding and settings; acknowledgement capture only if the fetched text still requires it | Screen present, content from server |
| H-PR-04 | Right of access | §164.524 | Patients use the app | "Download my records" (PDF/FHIR) after re-auth; delivery to a personal health app / API when the fetched text and backend support it; apply the fetched text's deadline, fee, and identity-verification limits to the flow (status tracking, no paywall where fees are barred, light identity checks) | Export flow, re-auth, status, fee handling per fetched text |
| H-PR-05 | Right to amend | §164.526 | Patients view records | "Request a correction" flow to the provider; never edits the source record | Flow exists |
| H-PR-06 | Directing a copy to a third party | §164.524 (the "direct" provisions) | Patients use the app and backend supports it | Transfer request (recipient + scope) limited to what the fetched text allows | Flow exists and scoped |
| H-PR-07 | Accounting of disclosures | §164.528 | PHI disclosed to third parties | Disclosure events (who/what/when/why) to backend; "who has seen my data" if required | Events on share/send paths |
| H-PR-08 | No impermissible disclosure | §164.502(a) | Analytics, ads, crash reporting, push, social sharing, third-party SDKs | No PHI in analytics, crash breadcrumbs, push payloads, deep links, URLs, share sheets; SDK allow-list | grep those calls for PHI |

### 5.3 Security Rule — technical safeguards

| ID | Topic | Fetch | Relevant when | iOS technique | Audit check |
|----|-------|-------|---------------|---------------|-------------|
| H-TS-01 | Unique user identification | §164.312(a)(2)(i) | Users sign in | Per-user accounts; tokens in Keychain `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` | No tokens in `UserDefaults`; no shared logins |
| H-TS-02 | Automatic logoff | §164.312(a)(2)(iii) | ePHI shown | Inactivity timer + lock on background; re-auth via `LAContext`; clear in-memory PHI on lock | Timer exists, covers background, tested |
| H-TS-03 | Encryption at rest | §164.312(a)(2)(iv), §164.402 ("unsecured PHI") | ePHI stored on device | `FileProtectionType.complete`; encrypted store or CryptoKit with Keychain keys; exclude from backup unless encrypted | File protection; backup exclusion; no plaintext caches |
| H-TS-04 | Emergency access | §164.312(a)(2)(ii) | Clinician app where blocked access could harm care | Break-glass access with reason, extra audit, post-hoc review | Flow exists and audited |
| H-TS-05 | Audit controls | §164.312(b), §164.308(a)(1)(ii)(D) | App reads/writes/exports/shares ePHI | Audit events (user, action, record ID, time, device) to backend; encrypted local queue; no PHI values in events | Audit calls on every PHI path |
| H-TS-06 | Integrity | §164.312(c) | App edits or caches ePHI | Server validation + ETag/version checks; HMAC on cached records | Integrity checks present |
| H-TS-07 | Person or entity authentication | §164.312(d) | Users sign in | OIDC (`ASWebAuthenticationSession` + PKCE), MFA (BP), biometric bound to Keychain `SecAccessControl` (not a `Bool`) | MFA; no biometric flag |
| H-TS-08 | Transmission security | §164.312(e) | ePHI sent over a network | HTTPS only, ATS on, TLS 1.2+, pinning for PHI endpoints (BP), no PHI in URLs | ATS keys; `http://`; pinning; query-string PHI |
| H-TS-09 | Role-based access (BP) | §164.308(a)(4), §164.312(a)(1) | More than one role | Server-enforced roles; client gating per role | Server checks + client gating |
| H-TS-10 | Revoke compromised sessions (BP) | §164.308(a)(3)(ii)(C), §164.308(a)(6) | Users sign in | Honour server revocation (401 → wipe session + local PHI); refresh-token rotation | 401 wipes data |

### 5.4 Security Rule — physical safeguards (device level)

| ID | Topic | Fetch | Relevant when | iOS technique | Audit check |
|----|-------|-------|---------------|---------------|-------------|
| H-PS-01 | Workstation / device security | §164.310(c) | ePHI on device | Require device passcode before storing ePHI (`canEvaluatePolicy(.deviceOwnerAuthentication)`) | Passcode check |
| H-PS-02 | Workstation use | §164.310(b) | ePHI on screen | App-switcher cover; `UIScreen.isCaptured` handling; no PHI in notifications | Snapshot cover; payloads |
| H-PS-03 | Device and media controls — disposal, re-use | §164.310(d) | ePHI on device | Logout wipes Keychain, stores, caches, temp files; pasteboard `localOnly` + expiry | Wipe path; pasteboard options |
| H-PS-04 | Device inventory / accountability | §164.310(d)(2)(iii) | Org-owned devices | Managed App Configuration, MDM wipe, device ID in audit events | MDM keys read |

### 5.5 Security Rule — administrative and organizational (app-touching parts)

| ID | Topic | Fetch | Relevant when | iOS technique | Audit check |
|----|-------|-------|---------------|---------------|-------------|
| H-AS-01 | Risk analysis and management | §164.308(a)(1)(ii)(A)–(B) | Always | App threat model in `docs/hipaa/risk-analysis.md`, updated with each PHI feature | Doc exists, current |
| H-AS-02 | Security incident procedures | §164.308(a)(6) | Always | Client security events (failed logins, integrity, pinning failures) to backend | Events emitted |
| H-AS-03 | Contingency plan | §164.308(a)(7) | Clinicians rely on the app, or offline mode | Encrypted offline read-only mode; encrypted outbox; graceful degradation | Offline + outbox encrypted |
| H-AS-04 | Business associate contracts for vendors | §164.308(b), §164.314(a) | Any SDK/service could receive ePHI | Vendor inventory (§7); block PHI to vendors without a BA contract | Every SDK classified |
| H-AS-05 | Protection from malicious software (BP: App Attest) | §164.308(a)(5)(ii)(B) | Always | App Attest / DeviceCheck, safe link handling, no arbitrary web content in PHI views | Integrity check present |
| H-AS-06 | Isolate PHI handling (BP) | §164.308(a)(4), §164.312(a)(1) | Always | PHI storage and crypto in one Data/Security module behind protocols | One PHI layer |

### 5.6 Breach notification

| ID | Topic | Fetch | Relevant when | iOS technique | Audit check |
|----|-------|-------|---------------|---------------|-------------|
| H-BN-01 | Breach readiness | §164.402–§164.410 | Always | Encryption at rest (H-TS-03) so lost-device data is not "unsecured PHI" as defined in the fetched §164.402; audit trail (H-TS-05) to identify affected records | H-TS-03 and H-TS-05 status |
| H-BN-02 | FTC rule for PHR vendors | 16 CFR §318.3–318.6 | Applicability = PHR vendor | Same controls; report the FTC notification duties from the fetched text | Applicability recorded |

Notification deadlines and thresholds come from the fetched sections. They are organisational processes; report them, don't build them unless asked.

### 5.7 Organisational checklist (not code — R6)

Fetch each section, then show the user a plain-language list of what it requires, logged as `Org — owner: <name or TBD>`:

| Item | Fetch |
|------|-------|
| Security official | §164.308(a)(2) |
| Privacy official and contact person | §164.530(a) |
| Workforce security and access management | §164.308(a)(3)–(4) |
| Security awareness training | §164.308(a)(5) |
| Privacy training | §164.530(b) |
| Sanction policy | §164.308(a)(1)(ii)(C), §164.530(e) |
| Business associate contracts | §164.308(b), §164.314, §164.504(e), §164.532 |
| Contingency plan (backup, recovery, emergency mode, testing) | §164.308(a)(7) |
| Periodic evaluation | §164.308(a)(8) |
| Breach notification procedure | §164.404–§164.410 |
| Policies, documentation, retention | §164.316, §164.530(i)–(j) |
| State law and other law (e.g. GDPR) | Outside HIPAA; tell the user to check with counsel |

---

## 6. Audit procedure for existing projects

### 6.1 Scope

Read-only. Skip `Pods/`, `.build/`, `DerivedData/`, `SourcePackages/`. Run §0.3 first. Audit only §5 rows whose **Relevant when** matches; list excluded rows with the reason. Judge each row against the **fetched** section text, not against this file.

### 6.2 What to check (minimum)

- PHI inventory: health-data model types and where they persist
- Storage: `UserDefaults`, Keychain attributes, file protection, store encryption, `URLCache`, backup exclusion
- Network: ATS keys, `http://`, pinning, PHI in query strings
- Logging/analytics/crash: `print`, `NSLog`, `os_log` without `.private`, SDK calls with PHI
- Session: inactivity timer, background lock, biometric implementation, logout wipe, 401 handling
- Screen privacy: app-switcher cover, capture handling, notifications, pasteboard
- Audit events on PHI paths
- Third-party SDKs (`Package.resolved` / `Podfile.lock`) and whether each can receive PHI
- Authorization / NPP / access / amendment flows, when relevant
- Existing docs: risk analysis, vendor/BA list

Cite `file:line` for every finding. Classify by reading the code, not file names.

### 6.3 Report format

```
## HIPAA audit — MedVault

Rules fetched: eCFR Title 45 as of <eCFR date>; Federal Register checked <date> (<new final rules or "none">)
Verdict: Uses HIPAA correctly | Uses HIPAA partially / incorrectly | Does not use HIPAA
Applicability (inferred): CE / BA / PHR vendor / unknown

| ID | Topic | Section | Status | Evidence |
|----|-------|---------|--------|----------|
| H-TS-03 | Encryption at rest | 164.312(a)(2)(iv) | ❌ Missing | `PatientStore.swift:42` writes JSON with default file protection |
| H-TS-08 | Transmission security | 164.312(e) | ⚠️ Incorrect | `Info.plist` `NSAllowsArbitraryLoads = true` |
| H-TS-01 | Unique user ID | 164.312(a)(2)(i) | ✅ Correct | `AuthService.swift:18` Keychain, ThisDeviceOnly |

Highest-risk gaps: …
Not checked (and why): …
```

Status values: `✅ Correct`, `⚠️ Partial`, `⚠️ Incorrect`, `❌ Missing`, `— Not applicable`, `⛔ Blocked — source unreachable`.

Then ask: **"Shall we use HIPAA regulations in this project?"** (yes / no), and continue with §4.5 step 5 or 6.

---

## 7. Decision log (workspace copy only)

Engineering guidance, not legal advice.

Do not delete rows; add a new row when something changes.

| Date | ID | Topic | Section | Decision | Reason / evidence | Status | Rules version |
|------|----|-------|---------|----------|-------------------|--------|---------------|
| 2026-12-08 | H0 | Use HIPAA in this project | — | Yes | The user answered **yes** to the HIPAA question at setup | — | — |
| 2026-12-08 | REG-CHECK | Live fetch (§0.3) | — | — | Sections fetched (eCFR `full` endpoint, date 2026-12-08, all HTTP 200; 164.312 and 164.308 returned 503 on the first try and succeeded on retry): 45 CFR 164.312, 164.308, 164.310, 164.402; 16 CFR 318.2, 318.3. `titles.json` reported Title 45 `up_to_date_as_of` 2026-12-09 at fetch time; the 164.312 text for 2026-12-08 and 2026-12-09 is identical. Federal Register (L4, part 164): final rule **2026-23429** "HIPAA Privacy Rule: Changes To Support Coordinated Care and Individual Engagement and Reduce Regulatory Burden" (published 2026-11-19, effective 2027-01-19, compliance 2027-07-19; amends 160.103, 164.501, .502, .506, .512, .514, .520, .532; revises 164.524; adds 164.525). No effect on MedVault because the patient-rights rows (H-PR-01..07) are not applicable. Proposed rules, not in force: 2025-01-06 Security Rule NPRM (2024-30983); 2026-01-14 tribal consultation on Privacy Rule modifications (2026-00561) | — | eCFR 2026-12-08 |
| 2026-12-08 | H-APP-01 | Applicability | 160.103; 16 CFR 318.2 | PHR vendor (FTC 16 CFR Part 318), possibly out of scope | Consumer app for one person's own records; no covered entity or business associate is involved. The app stores only patient-typed data, so it may lack the "technical capacity to draw information from multiple sources" in the §318.2 definition of a personal health record. On-device technical safeguards are implemented regardless | — | eCFR 2026-12-08 |
| 2026-12-08 | H-PHI-01 | Identify PHI and map data flows | 160.103; 164.308(a)(1)(ii)(A) | Implement | PHI inventory below; all `MedicalRecord` fields except `id` and timestamps treated as PHI | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-PHI-02 | Keep PHI out of extra stores | 164.308(a)(1)(ii)(B); 164.312(a)(2)(iv) | Implement | One encrypted SwiftData store; no record fields in `UserDefaults`, `URLCache`, logs, image caches, or notifications; only temp file is the protected PDF export | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-PR-01 | Minimum necessary | 164.502(b); 164.514(d) | Not applicable | No covered entity holds or discloses records; the patient owns all data; only user-initiated PDF export leaves the app | Not applicable — no covered entity, patient-owned data | eCFR 2026-12-08 |
| 2026-12-08 | H-PR-02 | Authorizations; agree/object | 164.508; 164.510 | Not applicable | Same reason as H-PR-01; no marketing, research, or third-party sharing | Not applicable — no covered entity, patient-owned data | eCFR 2026-12-08 |
| 2026-12-08 | H-PR-03 | Notice of Privacy Practices | 164.520 | Not applicable | Same reason as H-PR-01. An in-app privacy notice is still shown in Settings as a product feature | Not applicable — no covered entity, patient-owned data | eCFR 2026-12-08 |
| 2026-12-08 | H-PR-04 | Right of access | 164.524 | Not applicable | Same reason as H-PR-01; the patient already holds all data and can export it | Not applicable — no covered entity, patient-owned data | eCFR 2026-12-08 |
| 2026-12-08 | H-PR-05 | Right to amend | 164.526 | Not applicable | Same reason as H-PR-01; the patient edits their own records directly | Not applicable — no covered entity, patient-owned data | eCFR 2026-12-08 |
| 2026-12-08 | H-PR-06 | Directing a copy to a third party | 164.524 | Not applicable | Same reason as H-PR-01 | Not applicable — no covered entity, patient-owned data | eCFR 2026-12-08 |
| 2026-12-08 | H-PR-07 | Accounting of disclosures | 164.528 | Not applicable | Same reason as H-PR-01; exports are still recorded in the local activity log (H-TS-05) | Not applicable — no covered entity, patient-owned data | eCFR 2026-12-08 |
| 2026-12-08 | H-PR-08 | No impermissible disclosure | 164.502(a) | Implement | No third-party SDKs; no logging of record contents; no PHI in notifications, URLs, or deep links | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-01 | Unique user identification | 164.312(a)(2)(i) | Implement (adapted) | Single device owner, identified by device-owner authentication; no accounts | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-02 | Automatic logoff | 164.312(a)(2)(iii) | Implement | Lock after 5 minutes of inactivity and immediately on entering the background. 5 minutes is an organisation-chosen value: the section requires only a "predetermined time of inactivity" | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-03 | Encryption at rest | 164.312(a)(2)(iv); 164.402 | Implement | AES-GCM per record; 256-bit key in Keychain `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`; `FileProtectionType.complete`; store excluded from backup | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-04 | Emergency access | 164.312(a)(2)(ii) | Not applicable | No clinician users; the device owner is the only user | Not applicable — no clinician users | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-05 | Audit controls | 164.312(b); 164.308(a)(1)(ii)(D) | Implement | Encrypted local audit log (view, create, update, delete, export, erase, unlock, integrity failure); record IDs only, never contents | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-06 | Integrity | 164.312(c) | Implement | AES-GCM authentication tag with the record ID as authenticated data; altered or swapped payloads fail with `AppError.integrity` and are never shown | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-07 | Person or entity authentication | 164.312(d) | Implement | LocalAuthentication `.deviceOwnerAuthentication` (Face ID / Touch ID / passcode). MFA not applicable: no accounts | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-08 | Transmission security | 164.312(e) | Not applicable | No network transmission; the app makes no network calls | Not applicable — no network transmission | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-09 | Role-based access | 164.308(a)(4); 164.312(a)(1) | Not applicable | Single role (device owner) | Not applicable — single role | eCFR 2026-12-08 |
| 2026-12-08 | H-TS-10 | Revoke compromised sessions | 164.308(a)(3)(ii)(C); 164.308(a)(6) | Not applicable | No server sessions | Not applicable — no server sessions | eCFR 2026-12-08 |
| 2026-12-08 | H-PS-01 | Workstation / device security | 164.310(c) | Implement | Refuse to store records when the device has no passcode set | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-PS-02 | Workstation use | 164.310(b) | Implement | App-switcher privacy cover; content hidden while the screen is captured; no notifications | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-PS-03 | Device and media controls — disposal, re-use | 164.310(d)(2)(i)–(ii) | Implement | "Erase all data" wipes the store, audit log, Keychain key, and temp exports; pasteboard copies are `localOnly` with a 2-minute expiry | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-PS-04 | Device inventory / accountability | 164.310(d)(2)(iii) | Not applicable | Personal devices, no MDM | Not applicable — personal devices, no MDM | eCFR 2026-12-08 |
| 2026-12-08 | H-AS-01 | Risk analysis and management | 164.308(a)(1)(ii)(A)–(B) | Implement | Threat model in `docs/hipaa/risk-analysis.md` | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-AS-02 | Security incident procedures | 164.308(a)(6) | Implement | Failed unlocks and integrity failures recorded as audit events | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-AS-03 | Contingency plan | 164.308(a)(7) | Not applicable | No server dependency; data is always available offline on the device | Not applicable — no server dependency | eCFR 2026-12-08 |
| 2026-12-08 | H-AS-04 | Business associate contracts for vendors | 164.308(b); 164.314(a) | Not applicable | No vendors or SDKs (see vendor inventory) | Not applicable — no vendors or SDKs | eCFR 2026-12-08 |
| 2026-12-08 | H-AS-05 | Protection from malicious software | 164.308(a)(5)(ii)(B) | Implement (partial) | No web content and no links in PHI views. App Attest not applicable without a server | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-AS-06 | Isolate PHI handling | 164.308(a)(4); 164.312(a)(1) | Implement | Crypto, Keychain, auth, lock, and privacy in `Core/Security`; PHI persisted only through encrypted repositories | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-BN-01 | Breach readiness | 164.402–164.410 | Implement | Encryption at rest (H-TS-03) so data on a lost device is not "unsecured" as defined in §164.402; audit trail (H-TS-05) identifies affected record IDs | In progress | eCFR 2026-12-08 |
| 2026-12-08 | H-BN-02 | FTC rule for PHR vendors | 16 CFR 318.3–318.6 | Implement | Same controls as H-BN-01. If §318 applies, §318.3(a) requires notifying affected individuals, the FTC, and (for 500+ residents of a State) prominent media after a breach of unsecured PHR identifiable health information | In progress | eCFR 2026-12-08 |
| 2026-12-08 | ORG-01 | Security official | 164.308(a)(2) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-02 | Privacy official and contact person | 164.530(a) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-03 | Workforce security and access management | 164.308(a)(3)–(4) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-04 | Security awareness training | 164.308(a)(5) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-05 | Privacy training | 164.530(b) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-06 | Sanction policy | 164.308(a)(1)(ii)(C); 164.530(e) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-07 | Business associate contracts | 164.308(b); 164.314; 164.504(e); 164.532 | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-08 | Contingency plan (backup, recovery, emergency mode, testing) | 164.308(a)(7) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-09 | Periodic evaluation | 164.308(a)(8) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-10 | Breach notification procedure | 164.404–164.410; 16 CFR 318.3–318.6 | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-11 | Policies, documentation, retention | 164.316; 164.530(i)–(j) | Organisational | Not code (R6) | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-08 | ORG-12 | State law and other law (e.g. GDPR) | Outside HIPAA | Organisational | Check with counsel | Org — owner: TBD | eCFR 2026-12-08 |
| 2026-12-14 | H-PHI-01 | Identify PHI and map data flows | 160.103 | Status update | PHI inventory below; `MedicalRecord` documents its PHI fields | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-PHI-02 | Keep PHI out of extra stores | 164.312(a)(2)(iv) | Status update | Only store is the encrypted SwiftData container; no UserDefaults/URLCache use. `RecordsRepositoryTests.test_save_storesNoPlaintextHealthData` | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-PR-08 | No impermissible disclosure | 164.502(a) | Status update | No SDKs, no network code, no logging of record contents (code review of `MedVault/`) | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-TS-01 | Unique user identification (adapted) | 164.312(a)(2)(i) | Status update | Device owner only; `AppLockControllerTests` | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-TS-02 | Automatic logoff | 164.312(a)(2)(iii) | Status update | 5 min + background lock; `AppLockControllerTests` (timeout 299 s/300 s, activity reset, background), `CoordinatorTests` (lock tears down screens) | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-TS-03 | Encryption at rest | 164.312(a)(2)(iv) | Status update | AES-GCM verified by `RecordCipherTests`; Keychain `WhenUnlockedThisDeviceOnly` + non-synchronizable verified by `KeychainKeyStoreTests`; backup exclusion verified by `DataProtectionTests`. `FileProtectionType.complete` is set in code and the `default-data-protection` entitlement, but the simulator reports no protection class | Implemented — not verified (file protection class needs a run on a physical device) | eCFR 2026-12-08 |
| 2026-12-14 | H-TS-05 | Audit controls | 164.312(b) | Status update | `RecordsRepositoryTests` (create/update/view/delete events), `AuditRepositoryTests` (encrypted, ordered), UI test activity log shows unlock | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-TS-06 | Integrity | 164.312(c)(2) | Status update | `RecordCipherTests` (flipped byte, wrong AAD), `RecordsRepositoryTests` (tampered payload hidden + audited, payload swapped between records rejected) | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-TS-07 | Person or entity authentication | 164.312(d) | Status update | `AppLockControllerTests`, `ExportViewModelTests` (export re-authenticates); real Face ID/passcode prompt needs a device or enrolled simulator | Implemented — verified (logic); manual check on device | eCFR 2026-12-08 |
| 2026-12-14 | H-PS-01 | Workstation / device security | 164.310(c) | Status update | `AppLockControllerTests.test_unlock_withoutDevicePasscode_isRefused`, UI test `test_withoutDevicePasscode_unlockIsUnavailable` | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-PS-02 | Workstation use | 164.310(b) | Status update | `PrivacyShield` covers on resign-active and while `sceneCaptureState == .active`; no notifications used | Implemented — not verified (no automated test for app-switcher snapshot / screen capture; check manually) | eCFR 2026-12-08 |
| 2026-12-14 | H-PS-03 | Disposal, re-use | 164.310(d)(2)(i)–(ii) | Status update | `DataProtectionTests.test_eraseAll_removesRecordsAuditKeyAndExports`, export temp-file cleanup test, UI erase flow; pasteboard guard rewrites copies localOnly + 120 s expiry | Implemented — verified (pasteboard options not testable in XCTest) | eCFR 2026-12-08 |
| 2026-12-14 | H-AS-01 | Risk analysis | 164.308(a)(1)(ii)(A)–(B) | Status update | `docs/hipaa/risk-analysis.md` | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-AS-02 | Security incident procedures | 164.308(a)(6) | Status update | Unlock failures and integrity failures audited; covered by `AppLockControllerTests`, `RecordsRepositoryTests` | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-AS-06 | Isolate PHI handling | 164.308(a)(4) | Status update | Crypto/Keychain/auth in `Core/Security`; PHI only via repositories | Implemented — verified | eCFR 2026-12-08 |
| 2026-12-14 | H-BN-01 | Breach readiness | 164.402 | Status update | Depends on H-TS-03 (device file-protection check pending) and H-TS-05 (verified) | Implemented — not verified (see H-TS-03) | eCFR 2026-12-08 |
| 2026-12-14 | TEST-RUN | Full suite | — | — | `xcodebuild test`, iPhone 17 / iOS 26.5; result bundle `.kiro/test-results/final.xcresult` | — | eCFR 2026-12-08 |

Status values: `In progress`, `Implemented — verified`, `Implemented — not verified (<reason>)`, `Not applicable — <reason>`, `Already implemented — verified`, `Blocked — needs <fact>`, `Blocked — source unreachable`, `Org — owner: <name>`.

When a later REG-CHECK finds an amended section, re-check every row built against the older text and update it.

### Vendor / SDK inventory (H-AS-04)

| SDK / service | Receives PHI? | BA contract in place? | Notes |
|---------------|---------------|-----------------------|-------|
| None — no third-party SDKs or services | No | N/A | Apple frameworks only (`tech.md` §3). Adding any dependency requires a new row here first |

### PHI inventory (H-PHI-01)

| Data item | Source | Stored where | Sent to | Protection |
|-----------|--------|--------------|---------|------------|
| Record type, title, date, provider, notes | User entry | Encrypted SwiftData payload (`PersistedRecord`) | Nowhere, except user-initiated PDF export | AES-GCM + complete file protection + backup exclusion |
| Audit events | App | Encrypted SwiftData (`PersistedAuditEvent`) | Nowhere | AES-GCM, record IDs only |
| Exported PDF | App | Temp file | User-chosen share target | Complete file protection; deleted after the share sheet closes |

---

## 8. How other steering and agents use this file

- Every agent that touches PHI code runs §0.3 (or reuses the fetch from the same task) and works from fetched text only (R8).
- `ios-security-expert` audits every row not marked `Not applicable` against the fetched section, citing ID and section. Regression in an implemented control is **High**; plaintext ePHI at rest or in transit is **Critical**.
- `ios-development-expert` implements every selected row without asking per regulation and names the ID, section, and eCFR date in the commit body.
- `ios-test-expert` writes the §4.4 tests for each implemented row.
- `ios-code-review-expert` flags new PHI fields, SDKs, or roles with no Decision log row; newly relevant rows are then implemented automatically (§4.3).
- If the project answered **No** to H0, agents never add HIPAA controls on their own. They may mention the risk once.

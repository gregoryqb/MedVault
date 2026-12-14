---
inclusion: always
---
# MedVault — Design

Owns visual tokens, components, screen layout, accessibility, and motion for MedVault. Product
behaviour lives in `product.md`; stack and security in `tech.md` and `hipaa-compliance.md`; folders
in `structure.md`.

## 1. Design Sources

| Source | Value |
|--------|-------|
| Figma | None. Figma integration skipped (no Figma file) |
| Zeplin / Confluence | None |
| Screen images / mockups | None |
| Basis of this file | Generated tokens — no mockups. Apple Human Interface Guidelines and system components |

When mockups arrive, add them to §6 (screen map) and update tokens here first, never inline in views.

## 2. Platform and Layout Principles

| Item | Rule |
|------|------|
| UI framework | SwiftUI on iOS 26, hosted in `UIHostingController` by Coordinators |
| Layout | SwiftUI stacks, `List`, `Form`, `NavigationStack`. No fixed frames for text containers |
| Containers | Lists and detail screens use `.insetGrouped` style (system default for `Form`) |
| Sheets | Add/Edit and Export are sheets with their own `NavigationStack`, Cancel leading, primary action trailing |
| Toolbars | Primary action (`+`) trailing; secondary actions (Export, Settings) in the toolbar, not floating buttons |
| Orientation | Portrait and landscape; layouts must not clip at either |
| Spacing | Only `AppSpacing` values (§3.3); rely on system list/form insets before adding padding |

## 3. Design Tokens

Tokens are Swift enums in `MedVault/Core/DesignSystem/` (files `Colors.swift`, `Typography.swift`,
`Spacing.swift`, per `structure.md`). Views never use raw colors, font sizes, or numeric spacing.

### 3.1 Colors — `AppColor`

All colors are semantic system colors, so Light and Dark Mode work without asset variants.

| Token | Value | Use |
|-------|-------|-----|
| `AppColor.accent` | `.accentColor` | Buttons, links, selection, tint |
| `AppColor.background` | `Color(.systemGroupedBackground)` | Screen background |
| `AppColor.secondaryBackground` | `Color(.secondarySystemGroupedBackground)` | Rows, cells, cards |
| `AppColor.textPrimary` | `.primary` | Titles, body |
| `AppColor.textSecondary` | `.secondary` | Dates, provider, footnotes |
| `AppColor.destructive` | `.red` | Delete, Erase all data |
| `AppColor.recordType(_:)` | see table below | Badge and row icon tint |

| `RecordType` | Color |
|--------------|-------|
| `visit` | `.blue` |
| `labResult` | `.purple` |
| `medication` | `.green` |
| `allergy` | `.red` |
| `immunization` | `.teal` |
| `other` | `.gray` |

```swift
enum AppColor {
    static let accent = Color.accentColor
    static let background = Color(.systemGroupedBackground)
    static let secondaryBackground = Color(.secondarySystemGroupedBackground)
    static let destructive = Color.red

    static func recordType(_ type: RecordType) -> Color {
        switch type {
        case .visit: .blue
        case .labResult: .purple
        case .medication: .green
        case .allergy: .red
        case .immunization: .teal
        case .other: .gray
        }
    }
}
```

Color is never the only signal: every record type also shows its symbol (§4) and name.

### 3.2 Typography — `AppFont`

Dynamic Type text styles only. No fixed point sizes, no custom fonts.

| Token | Text style | Use |
|-------|-----------|-----|
| `AppFont.largeTitle` | `.largeTitle` | Lock screen title |
| `AppFont.title2` | `.title2` | Detail header title |
| `AppFont.headline` | `.headline` | Row title, section emphasis |
| `AppFont.body` | `.body` | Notes, form fields, buttons |
| `AppFont.subheadline` | `.subheadline` | Row provider, secondary detail |
| `AppFont.footnote` | `.footnote` | Section footers, export warning |
| `AppFont.caption` | `.caption` | Badge text, dates in rows |

```swift
enum AppFont {
    static let largeTitle = Font.largeTitle
    static let title2 = Font.title2
    static let headline = Font.headline
    static let body = Font.body
    static let subheadline = Font.subheadline
    static let footnote = Font.footnote
    static let caption = Font.caption
}
```

### 3.3 Spacing — `AppSpacing`

| Token | Points | Use |
|-------|--------|-----|
| `xs` | 4 | Icon-to-text in badges |
| `s` | 8 | Stack spacing inside a row |
| `m` | 12 | Between row icon and text block |
| `l` | 16 | Screen content padding (non-list screens) |
| `xl` | 24 | Between groups on Lock / empty screens |
| `xxl` | 32 | Top spacing above hero symbol |

```swift
enum AppSpacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}
```

## 4. Iconography

SF Symbols only, rendered with `.symbolRenderingMode(.hierarchical)` and tinted by
`AppColor.recordType(_:)`. The symbol name lives on `RecordType` (one source of truth).

| `RecordType` | SF Symbol |
|--------------|-----------|
| `visit` | `stethoscope` |
| `labResult` | `testtube.2` |
| `medication` | `pills` |
| `allergy` | `allergens` |
| `immunization` | `syringe` |
| `other` | `doc.text` |

| Context | SF Symbol |
|---------|-----------|
| App / lock / privacy cover | `lock.shield` |
| Add record | `plus` |
| Export | `square.and.arrow.up` |
| Settings | `gearshape` |
| Filter | `line.3.horizontal.decrease.circle` |

## 5. Components (`Core/DesignSystem/Components/`)

| Component | Purpose | Inputs |
|-----------|---------|--------|
| `RecordTypeBadge` | Capsule with type symbol + localized type name, tinted per type | `RecordType` |
| `RecordRow` | List row: type symbol, title (`headline`), provider (`subheadline`), date (`caption`) | `MedicalRecord` (display fields only) |
| `PrivacyCoverView` | Full-screen cover for the app switcher and screen capture: `lock.shield` symbol + "MedVault" on `AppColor.background`. Shows no record data | none |

```swift
struct RecordTypeBadge: View {
    let type: RecordType
    var body: some View {
        Label(type.displayName, systemImage: type.symbolName)
            .font(AppFont.caption)
            .padding(.horizontal, AppSpacing.s)
            .padding(.vertical, AppSpacing.xs)
            .foregroundStyle(AppColor.recordType(type))
            .background(AppColor.recordType(type).opacity(0.15), in: .capsule)
            .accessibilityLabel("Type: \(type.displayName)")
    }
}
```

Add a new component here only when two or more screens need it.

## 6. Screen Map

No mockups exist; each screen is defined by the description below.

| Screen | View | Layout and content |
|--------|------|--------------------|
| Lock | `LockView` | Centered `lock.shield` symbol (`largeTitle` scale), "MedVault" title, "Unlock" `.borderedProminent` button. **Passcode-required state:** explains that a device passcode must be set before records can be stored; no Unlock button |
| Record list | `RecordListView` | `List` of `RecordRow`, `.searchable`, type filter `Menu` in toolbar, `+` toolbar button, Export and Settings toolbar items. Empty: `ContentUnavailableView` ("No Records", add hint). No search/filter results: `ContentUnavailableView.search`. Swipe to delete |
| Record detail | `RecordDetailView` | Grouped `List`/`Form` sections: header (title, `RecordTypeBadge`, date), Provider, Notes. Toolbar Edit. Delete button (destructive) with `confirmationDialog` |
| Add / Edit | `RecordEditorView` (sheet) | `Form`: type `Picker`, title `TextField`, `DatePicker`, provider `TextField`, notes `TextField(axis: .vertical)`. Cancel / Save; Save disabled until title is non-empty (trimmed) |
| Export | `ExportView` (sheet) | Scope `Picker` (all records / one type), record count, "Export PDF" `.borderedProminent` button, `footnote` that the PDF leaves MedVault's protection once shared |
| Settings | `SettingsView` | **Security** section: Auto-lock row showing "5 minutes", Activity log link (`AuditLogView`), Privacy notice link (`PrivacyNoticeView`). **Danger zone** section: "Erase all data" destructive button with destructive `confirmationDialog` |

## 7. Light / Dark Mode

- Only semantic system colors (§3.1). No hard-coded `Color(red:green:blue:)` or hex.
- Check every screen in both modes and with Increase Contrast on.
- `PrivacyCoverView` uses `AppColor.background`, so it matches the current appearance.

## 8. Accessibility

| Requirement | Rule |
|-------------|------|
| Dynamic Type | `AppFont` styles only; test up to accessibility sizes (AX5). Rows wrap, never truncate titles to one line at AX sizes |
| VoiceOver | Every icon-only button has `accessibilityLabel` ("Add record", "Export", "Settings", "Filter by type"). `RecordRow` is one combined element: "<title>, <type>, <provider>, <date>" |
| Touch targets | Minimum 44 × 44 pt for every tappable control |
| Contrast | System colors meet contrast in both modes; record-type color is never the only cue |
| Identifiers | `accessibilityIdentifier` uses `screen.element`, e.g. `lock.unlockButton`, `recordList.addButton`, `recordList.row.<id>`, `recordEditor.saveButton`, `export.exportButton`, `settings.eraseButton` |
| Privacy | VoiceOver labels never include record contents on the Lock screen or `PrivacyCoverView` |

```swift
Button("Unlock", action: viewModel.unlock)
    .buttonStyle(.borderedProminent)
    .accessibilityIdentifier("lock.unlockButton")
```

## 9. Animation Guidelines

- Use system defaults: `NavigationStack` pushes, sheet presentation, `List` insert/delete, and
  `withAnimation` with the default curve. No custom durations or springs.
- Respect Reduce Motion: read `@Environment(\.accessibilityReduceMotion)` and drop non-essential
  motion (for example the Lock symbol effect).
- The privacy cover and lock appear **without** animation, so no record content is visible during
  a transition.

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion

Image(systemName: "lock.shield")
    .symbolEffect(.bounce, value: reduceMotion ? 0 : attempts)
```

## 10. Visual Consistency Rules

All new and updated UI:

1. Uses a clean, modern, polished design.
2. Works correctly in both Light and Dark Mode.
3. Follows current SwiftUI best practices and the Apple Human Interface Guidelines.
4. Follows this project's design system (`AppColor`, `AppFont`, `AppSpacing`, the components in §5)
   rather than one-off styling.
5. Avoids unnecessary visual complexity.
6. Does not change or break existing navigation, behaviour, or functionality unless explicitly
   requested.

## 11. Anti-Patterns

| Don't | Do instead |
|-------|-----------|
| `.font(.system(size: 17))` | `AppFont.body` |
| `.padding(10)` or other raw numbers | `AppSpacing` tokens |
| `Color(hex:)`, RGB literals | `AppColor` semantic tokens |
| Custom images for record types | SF Symbols from §4 |
| Record title or notes in the privacy cover, Lock screen, or VoiceOver hints there | Static "MedVault" branding only |
| Custom empty-state views | `ContentUnavailableView` |
| Destructive action without confirmation | `confirmationDialog` with a destructive role |
| Custom transition animations on lock/unlock | No animation; content must not flash |
| Tappable area smaller than 44 pt | `.frame(minWidth: 44, minHeight: 44)` or `.contentShape` |
| Missing `accessibilityIdentifier` on controls used by UI tests | `screen.element` identifiers (§8) |

import SwiftUI

/// Semantic colors. System colors adapt to Light and Dark Mode automatically.
enum AppColor {
    static let accent = Color.accentColor
    static let background = Color(uiColor: .systemGroupedBackground)
    static let secondaryBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let primaryText = Color.primary
    static let secondaryText = Color.secondary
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

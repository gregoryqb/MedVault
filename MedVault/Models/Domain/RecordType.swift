import Foundation

/// The kind of medical record. Raw values are persisted inside the encrypted payload,
/// so never rename an existing case.
enum RecordType: String, Codable, CaseIterable, Identifiable, Sendable {
    case visit
    case labResult
    case medication
    case allergy
    case immunization
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .visit: String(localized: "Visit")
        case .labResult: String(localized: "Lab result")
        case .medication: String(localized: "Medication")
        case .allergy: String(localized: "Allergy")
        case .immunization: String(localized: "Immunization")
        case .other: String(localized: "Other")
        }
    }

    var symbolName: String {
        switch self {
        case .visit: "stethoscope"
        case .labResult: "testtube.2"
        case .medication: "pills"
        case .allergy: "allergens"
        case .immunization: "syringe"
        case .other: "doc.text"
        }
    }
}

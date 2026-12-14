import Foundation

/// One entry in the local audit log (H-TS-05, 45 CFR 164.312(b)).
/// Holds only the action, an optional record ID, and a timestamp — never record contents.
struct AuditEvent: Identifiable, Equatable, Codable, Sendable {
    enum Action: String, Codable, CaseIterable, Sendable {
        case unlocked
        case unlockFailed
        case locked
        case recordViewed
        case recordCreated
        case recordUpdated
        case recordDeleted
        case exported
        case integrityFailure
        case dataErased

        var displayName: String {
            switch self {
            case .unlocked: String(localized: "Unlocked")
            case .unlockFailed: String(localized: "Unlock failed")
            case .locked: String(localized: "Locked")
            case .recordViewed: String(localized: "Record viewed")
            case .recordCreated: String(localized: "Record created")
            case .recordUpdated: String(localized: "Record updated")
            case .recordDeleted: String(localized: "Record deleted")
            case .exported: String(localized: "Records exported")
            case .integrityFailure: String(localized: "Integrity check failed")
            case .dataErased: String(localized: "All data erased")
            }
        }

        /// Security events (H-AS-02) are highlighted in the activity log.
        var isSecurityEvent: Bool {
            self == .unlockFailed || self == .integrityFailure || self == .dataErased
        }
    }

    let id: UUID
    let action: Action
    let recordID: UUID?
    /// Number of records affected, used for exports.
    let count: Int?
    let timestamp: Date

    init(id: UUID = UUID(), action: Action, recordID: UUID? = nil, count: Int? = nil, timestamp: Date = .now) {
        self.id = id
        self.action = action
        self.recordID = recordID
        self.count = count
        self.timestamp = timestamp
    }
}

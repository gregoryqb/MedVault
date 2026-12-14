import Foundation
import SwiftData

/// Stored form of an `AuditEvent`. `timestamp` stays in plaintext for ordering; the action and
/// record ID are inside the encrypted `payload`.
@Model
final class PersistedAuditEvent {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    var payload: Data

    init(id: UUID, timestamp: Date, payload: Data) {
        self.id = id
        self.timestamp = timestamp
        self.payload = payload
    }
}
